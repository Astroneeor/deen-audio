import 'dart:async';

import 'package:http/http.dart' as http;

import '../../../core/storage/file_store.dart';
import 'catalog.dart';
import 'download_callbacks.dart';
import 'download_removal.dart';
import 'download_models.dart';
import 'download_queue.dart';
import 'download_repository.dart';
import 'download_transfer.dart';
import 'timings_fetcher.dart';

/// Downloads catalog files on the user's request, at most [maxConcurrent] at
/// a time, into [pathFor] (`audio/` or `content/<packId>/<fileName>`) via a
/// `.part` file renamed once verified. State lives in `download_items`, so
/// an interrupted download resumes after a restart; nothing starts without
/// a call from the user. Every request for a file bumps its generation
/// synchronously so the last call wins; a pack pause or delete bumps the
/// pack's, stopping an [enqueuePack] still walking it.
class DownloadService {
  DownloadService({
    required http.Client client,
    required FileStore files,
    required DownloadRepository repo,
    required this.catalog,
    this.maxConcurrent = 2,
    this.stallTimeout = const Duration(seconds: 30),
    this.progressInterval = const Duration(milliseconds: 500),
    this.onFileDone,
    this.onFileRemoved,
    this.registeredFiles,
    this.timings,
  }) : _client = client,
       _files = files,
       _repo = repo {
    _queue = DownloadQueue(
      maxConcurrent: maxConcurrent,
      createTransfer: _transferFor,
      onFinished: _finished,
    );
  }

  /// Store roots: downloaded audio, and content files (hadith, …).
  static const audioDir = 'audio', contentDir = 'content';

  /// The store directory holding [pack]'s files.
  static String dirFor(CatalogPack pack) =>
      '${pack.kind.isImported ? contentDir : audioDir}/${pack.id}';

  final http.Client _client;
  final FileStore _files;
  final DownloadRepository _repo;
  final Catalog catalog;
  final int maxConcurrent;
  final Duration stallTimeout;
  final Duration progressInterval;

  /// Called once a file (and its timings) is in place.
  final FileDoneCallback? onFileDone;

  /// Called when a downloaded file is deleted.
  final void Function(CatalogFile)? onFileRemoved;

  /// Which files already have a Library track: a finished reciter file
  /// without one gets [onFileDone] again (on enqueue and at [restore]).
  final RegisteredFilesQuery? registeredFiles;

  /// Fetches ayah timings once a file's audio is in place (null: none).
  final TimingsFetcher? timings;

  late final DownloadQueue _queue;
  final Map<String, int> _generation = {};
  final Map<String, int> _packGeneration = {};
  late final _remover = DownloadRemover(
    catalog: catalog,
    files: _files,
    repo: _repo,
    pathFor: pathFor,
    onRemoved: onFileRemoved,
  );
  bool _disposed = false;
  static String pathFor(CatalogPack pack, CatalogFile file) =>
      '${dirFor(pack)}/${file.fileName}';

  int _bump(String id) => _generation[id] = (_generation[id] ?? 0) + 1;

  void _bumpPack(String? id) {
    if (id != null) _packGeneration.update(id, (g) => g + 1, ifAbsent: () => 1);
  }

  /// Queues [fileId] (a no-op if queued or running; a file done, or on disk
  /// with the catalog size, only gets missing timings and track). Resumes a
  /// paused or failed file once a draining pause ends; after a delete still
  /// in progress it starts afresh. Throws [ArgumentError] for an unknown id.
  Future<void> enqueueFile(String fileId) async {
    final (pack, file) = catalog.requireFile(fileId);
    final running = _queue.active(fileId);
    if (_disposed ||
        _queue.isWaiting(fileId) ||
        (running != null && !running.aborted)) {
      return;
    }
    final gen = _bump(fileId);
    bool superseded() => _disposed || _generation[fileId] != gen;
    if (running != null) await _queue.drained(fileId);
    await _remover.pending(fileId);

    final path = pathFor(pack, file);
    final existing = await _repo.get(fileId);
    if (superseded()) return;
    if (await _files.exists(path)) {
      if (existing?.status == DownloadStatus.done) {
        await timings?.fetch(file, path);
        return _reRegister([fileId]);
      }
      final size = await _files.size(path);
      if (size == file.sizeBytes && !superseded()) {
        await _repo.record(pack.id, file, path, DownloadStatus.done, size);
        return _finished(fileId, TransferOutcome.done);
      }
    }
    final partSize = await _files.size('$path.part');
    if (superseded()) return;
    await _repo.record(pack.id, file, path, DownloadStatus.queued, partSize);
    if (!superseded()) _queue.add(fileId);
  }

  /// Queues every file of [packId] in catalog order, stopping if the pack
  /// is paused or deleted meanwhile.
  Future<void> enqueuePack(String packId) async {
    final files = catalog.requirePack(packId).files;
    final gen = _packGeneration[packId];
    for (final f in files) {
      if (_packGeneration[packId] != gen) return;
      await enqueueFile(f.id);
    }
  }

  /// Resumes a paused or failed file.
  Future<void> resume(String fileId) => enqueueFile(fileId);

  /// Resumes the paused and failed files of [packId].
  Future<void> resumePack(String packId) async {
    final ids = _ids(packId);
    const resumable = {DownloadStatus.paused, DownloadStatus.failed};
    for (final item in await _repo.getAll()) {
      if (ids.contains(item.fileId) && resumable.contains(item.status)) {
        await enqueueFile(item.fileId);
      }
    }
  }

  /// Pauses a queued or running file, keeping its `.part`.
  Future<void> pause(String fileId) => _pauseAll({fileId});

  Future<void> pausePack(String packId) =>
      _pauseAll(_ids(packId), pack: packId);

  /// Stops a download and removes its `.part` and row (as [deleteFile]).
  Future<void> cancel(String fileId) => _deleteAll({fileId});

  /// Deletes a file (finished or partial), its timings, row and track.
  Future<void> deleteFile(String fileId) => _deleteAll({fileId});

  /// Deletes every file of [packId] and the pack's directory.
  Future<void> deletePack(String packId) async {
    final pack = catalog.requirePack(packId);
    await _deleteAll(_ids(packId), dir: dirFor(pack), pack: packId);
  }

  Future<void> _pauseAll(Set<String> ids, {String? pack}) async {
    _bumpPack(pack);
    final gens = {for (final id in ids) id: _bump(id)};
    _queue.removeWaiting(ids);
    await _queue.stop(ids);
    const unfinished = {DownloadStatus.queued, DownloadStatus.running};
    for (final id in ids) {
      if (_generation[id] != gens[id]) continue; // resumed meanwhile
      final item = await _repo.get(id);
      if (item != null && unfinished.contains(item.status)) {
        await _repo.setStatus(id, DownloadStatus.paused);
      }
    }
  }

  /// Deletes [ids] (and [dir]); see [DownloadRemover.remove].
  Future<void> _deleteAll(Set<String> ids, {String? dir, String? pack}) {
    _bumpPack(pack);
    ids.forEach(_bump);
    _queue.removeWaiting(ids);
    return _remover.remove(ids, dir: dir, stop: () => _queue.stop(ids));
  }

  /// Call once at startup: unfinished downloads become paused and finished
  /// files missing their Library track get it back. No network request.
  Future<void> restore() async {
    await _repo.pauseUnfinished();
    await _reRegister([
      for (final item in await _repo.getAll())
        if (item.status == DownloadStatus.done) item.fileId,
    ]);
  }

  Future<void> _reRegister(List<String> doneIds) => reRegisterMissing(
    doneIds,
    catalog,
    registeredFiles,
    onFileDone,
    pathFor: pathFor,
  );

  /// Bytes used by downloaded (and partial) files.
  Future<int> usedBytes() async =>
      await _files.usedBytes(audioDir) + await _files.usedBytes(contentDir);

  /// Completes when nothing is queued or running.
  Future<void> whenIdle() => _queue.whenIdle();

  /// Aborts transfers without changing their rows (the next [restore] marks
  /// them paused).
  Future<void> dispose() async {
    _disposed = true;
    await _queue.close();
  }

  DownloadTransfer _transferFor(String fileId) {
    final (pack, file) = catalog.requireFile(fileId);
    return DownloadTransfer(
      client: _client,
      files: _files,
      repo: _repo,
      file: file,
      relativePath: pathFor(pack, file),
      stallTimeout: stallTimeout,
      progressInterval: progressInterval,
    );
  }

  Future<void> _finished(String fileId, TransferOutcome outcome) async {
    if (outcome != TransferOutcome.done) return;
    final (pack, file) = catalog.requireFile(fileId);
    final path = pathFor(pack, file);
    await timings?.fetch(file, path);
    runLogged(() => onFileDone?.call(pack, file, path));
  }

  Set<String> _ids(String packId) =>
      catalog.requirePack(packId).files.map((f) => f.id).toSet();
}
