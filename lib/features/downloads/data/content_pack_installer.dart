import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:isolate';
import 'dart:typed_data';

import 'package:rxdart/rxdart.dart';

import '../../../core/storage/file_store.dart';
import '../../hadith/data/fawaz_edition_parser.dart';
import '../../hadith/data/hadeethenc_categories.dart';
import '../../hadith/data/hadeethenc_checkpoint.dart';
import '../../hadith/data/hadeethenc_parser.dart';
import '../../hadith/data/hadith_import.dart';
import '../../hadith/data/hadith_importer.dart';
import 'catalog.dart';
import 'content_pack_store.dart';

/// Runs [task] off the UI isolate ([Isolate.run] in the app; inline in tests).
typedef BackgroundRunner = Future<R> Function<R>(FutureOr<R> Function() task);

/// Where an import stands.
enum InstallPhase { parsing, categories, writing, done, failed }

/// Progress of one pack's import, for the Downloads and Hadith screens.
class InstallProgress {
  const InstallProgress(
    this.phase, {
    this.fraction,
    this.error,
    this.partial = false,
  });

  final InstallPhase phase;

  /// Failed, but the pack is installed: only its categories are missing.
  final bool partial;

  /// 0–1 while fetching categories; null otherwise.
  final double? fraction;
  final String? error;

  bool get busy => phase != InstallPhase.done && phase != InstallPhase.failed;
}

/// Imports a downloaded content pack file into the content tables: parses it
/// on a background isolate, then writes it and records the installed version
/// in `content_packs` in one transaction. HadeethEnc's file has no
/// categories (they take about 450 requests): a first install stores its
/// hadith at once, readable and searchable, then fetches the categories and
/// writes again with them. A category fetch that fails keeps what it got in
/// a checkpoint beside the file, and the next import continues from it; a
/// re-import or update of an installed pack replaces it only when complete.
/// Runs only after a download the user asked for.
class ContentPackInstaller {
  ContentPackInstaller({
    required FileStore files,
    required HadithImporter hadith,
    required ContentPackStore store,
    required HadeethEncCategoryFetcher Function() categories,
    BackgroundRunner? runner,
  }) : _files = files,
       _hadith = hadith,
       _store = store,
       _categories = categories,
       _runner = runner ?? _isolateRun;

  static Future<R> _isolateRun<R>(FutureOr<R> Function() task) =>
      Isolate.run(task);

  final FileStore _files;
  final HadithImporter _hadith;
  final ContentPackStore _store;
  final HadeethEncCategoryFetcher Function() _categories;
  final BackgroundRunner _runner;
  final _progress = BehaviorSubject<Map<String, InstallProgress>>.seeded(
    const {},
  );
  final _running = <String, Future<InstallProgress>>{};

  /// Imports in progress (or just finished / failed), by pack id.
  Stream<Map<String, InstallProgress>> get progress => _progress.stream;

  /// Imports [pack] from the file at [relativePath] in the store. A second
  /// call while one runs returns the running import. Never throws: a failure
  /// is reported through [progress], logged, and returned as the final
  /// state ([InstallPhase.done] or [InstallPhase.failed]).
  Future<InstallProgress> install(
    CatalogPack pack,
    String relativePath, {
    String? searchPath,
  }) => _running[pack.id] ??= _install(pack, relativePath, searchPath)
      .whenComplete(() {
        // Not `=> remove(...)`: that returns this very future, and
        // whenComplete would wait on it forever.
        _running.remove(pack.id);
      });

  /// Imports [pack] once every one of its files is downloaded (the files
  /// at [pathOf]); does nothing while one is still missing.
  Future<void> installWhenComplete(
    CatalogPack pack,
    String Function(CatalogFile file) pathOf,
  ) async {
    final paths = [for (final f in pack.files) pathOf(f)];
    for (final p in paths) {
      if (!await _files.exists(p)) return;
    }
    await install(pack, paths.first, searchPath: paths.elementAtOrNull(1));
  }

  Future<Uint8List> _read(String path) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in _files.openRead(path)) {
      bytes.add(chunk);
    }
    return bytes.takeBytes();
  }

  /// Shows [error] as [packId]'s failed import (e.g. an update whose
  /// download failed before the import began).
  InstallProgress reportFailure(
    String packId,
    Object error, {
    bool partial = false,
  }) => _set(
    packId,
    InstallProgress(InstallPhase.failed, error: '$error', partial: partial),
  );

  Future<InstallProgress> _install(
    CatalogPack pack,
    String relativePath,
    String? searchPath,
  ) async {
    CategoryCheckpoint? checkpoint;
    var stored = false;
    try {
      _set(pack.id, const InstallProgress(InstallPhase.parsing));
      final main = await _read(relativePath);
      final search = searchPath == null ? null : await _read(searchPath);
      var data = await _parse(_runner, pack, main, search);
      if (pack.format == PackFormat.hadeethencCsv) {
        if (await _store.get(pack.id) == null) {
          _set(pack.id, const InstallProgress(InstallPhase.writing));
          await _hadith.write(data, record: () => _record(pack, data.version));
          stored = true;
        }
        _set(pack.id, const InstallProgress(InstallPhase.categories));
        checkpoint = FileCategoryCheckpoint(
          _files,
          '$relativePath.categories',
          tag: '${pack.id} ${data.language} v${data.version}',
        );
        final (categories, links) = await _categories().fetch(
          collectionId: pack.id,
          knownIds: {for (final h in data.hadiths) h.hadith.number},
          checkpoint: checkpoint,
          onProgress: (done, total) => _set(
            pack.id,
            InstallProgress(InstallPhase.categories, fraction: done / total),
          ),
        );
        data = data.withCategories(categories, links);
      }
      _set(pack.id, const InstallProgress(InstallPhase.writing));
      final version = data.version;
      await _hadith.write(data, record: () => _record(pack, version));
      await checkpoint?.clear();
      return _set(pack.id, const InstallProgress(InstallPhase.done));
    } catch (e, st) {
      await checkpoint?.close();
      developer.log(
        'Import of ${pack.id} failed',
        name: 'content',
        error: e,
        stackTrace: st,
      );
      return reportFailure(pack.id, e, partial: stored);
    }
  }

  Future<void> _record(CatalogPack pack, String version) =>
      _store.markInstalled(
        id: pack.id,
        kind: pack.kind.name,
        title: pack.title,
        version: version,
        attribution: pack.attribution ?? pack.sourceName,
        sourceUrl: pack.sourceUrl,
        language: pack.language,
        updateCheckUrl: pack.updateCheckUrl?.replaceAll('{version}', version),
      );

  /// Static, so the isolate closures capture only plain values.
  static Future<HadithImport> _parse(
    BackgroundRunner runner,
    CatalogPack pack,
    Uint8List bytes,
    Uint8List? searchBytes,
  ) {
    final id = pack.id, title = pack.title, titleAr = pack.titleArabic;
    final language = pack.language ?? 'en', version = pack.version ?? '';
    return switch (pack.format) {
      PackFormat.hadeethencCsv => runner(
        () => HadeethEncParser.parse(
          utf8.decode(bytes),
          collectionId: id,
          title: title,
          language: language,
        ),
      ),
      PackFormat.fawazEdition => runner(
        () => FawazEditionParser.parse(
          utf8.decode(bytes),
          collectionId: id,
          title: title,
          titleArabic: titleAr,
          version: version,
          searchJson: searchBytes == null ? null : utf8.decode(searchBytes),
        ),
      ),
      null => throw ArgumentError('Pack ${pack.id} has no format'),
    };
  }

  /// Removes everything [pack] imported (its files are deleted by the
  /// download service).
  Future<void> uninstall(CatalogPack pack) async {
    await _running[pack.id];
    if (pack.kind == PackKind.hadithCollection) await _hadith.remove(pack.id);
    await _store.remove(pack.id);
    final next = {..._progress.value}..remove(pack.id);
    _progress.add(next);
  }

  InstallProgress _set(String id, InstallProgress p) {
    _progress.add({..._progress.value, id: p});
    return p;
  }

  Future<void> dispose() => _progress.close();
}
