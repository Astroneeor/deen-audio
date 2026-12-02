import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:isolate';
import 'dart:typed_data';

import 'package:rxdart/rxdart.dart';

import '../../../core/storage/file_store.dart';
import '../../hadith/data/fawaz_edition_parser.dart';
import '../../hadith/data/hadeethenc_categories.dart';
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
  const InstallProgress(this.phase, {this.fraction, this.error});

  final InstallPhase phase;

  /// 0–1 while fetching categories; null otherwise.
  final double? fraction;
  final String? error;

  bool get busy => phase != InstallPhase.done && phase != InstallPhase.failed;
}

/// Imports a downloaded content pack file into the content tables: parses it
/// on a background isolate, fetches what the file lacks (HadeethEnc's
/// categories), writes it in one transaction and records the installed
/// version in `content_packs`. Runs only after a download the user asked for.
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
  final _running = <String, Future<void>>{};

  /// Imports in progress (or just finished / failed), by pack id.
  Stream<Map<String, InstallProgress>> get progress => _progress.stream;

  /// Imports [pack] from the file at [relativePath] in the store. A second
  /// call while one runs returns the running import. Never throws: a failure
  /// is reported through [progress] and logged.
  Future<void> install(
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

  Future<void> _install(
    CatalogPack pack,
    String relativePath,
    String? searchPath,
  ) async {
    try {
      _set(pack.id, const InstallProgress(InstallPhase.parsing));
      final main = await _read(relativePath);
      final search = searchPath == null ? null : await _read(searchPath);
      var data = await _parse(_runner, pack, main, search);
      if (pack.format == PackFormat.hadeethencCsv) {
        _set(pack.id, const InstallProgress(InstallPhase.categories));
        final (categories, links) = await _categories().fetch(
          collectionId: pack.id,
          knownIds: {for (final h in data.hadiths) h.hadith.number},
          onProgress: (done, total) => _set(
            pack.id,
            InstallProgress(InstallPhase.categories, fraction: done / total),
          ),
        );
        data = data.withCategories(categories, links);
      }
      _set(pack.id, const InstallProgress(InstallPhase.writing));
      await _hadith.write(data);
      await _store.markInstalled(
        id: pack.id,
        kind: pack.kind.name,
        title: pack.title,
        version: data.version,
        attribution: pack.attribution ?? pack.sourceName,
        sourceUrl: pack.sourceUrl,
        language: pack.language,
        updateCheckUrl: pack.updateCheckUrl?.replaceAll(
          '{version}',
          data.version,
        ),
      );
      _set(pack.id, const InstallProgress(InstallPhase.done));
    } catch (e, st) {
      developer.log(
        'Import of ${pack.id} failed',
        name: 'content',
        error: e,
        stackTrace: st,
      );
      _set(pack.id, InstallProgress(InstallPhase.failed, error: '$e'));
    }
  }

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
    await _running[pack.id]?.catchError((Object _) {});
    if (pack.kind == PackKind.hadithCollection) await _hadith.remove(pack.id);
    await _store.remove(pack.id);
    final next = {..._progress.value}..remove(pack.id);
    _progress.add(next);
  }

  void _set(String id, InstallProgress p) =>
      _progress.add({..._progress.value, id: p});

  Future<void> dispose() => _progress.close();
}
