import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/models/content_pack.dart';
import '../../../core/storage/file_store.dart';
import '../../hadith/data/hadeethenc_parser.dart';
import 'catalog.dart';
import 'content_pack_installer.dart';
import 'content_pack_store.dart';
import 'download_service.dart';

/// What an update check found.
enum UpdateStatus { upToDate, available, unknown }

/// The result of [ContentUpdates.check].
typedef UpdateCheck = ({UpdateStatus status, String? latest});

/// Checks a content pack's source for a newer version and installs it, both
/// only when the user asks. HadeethEnc's terms ask that republished texts
/// be kept up to date, so its pack offers this on the hadith screen.
class ContentUpdates {
  ContentUpdates({
    required http.Client client,
    required FileStore files,
    required ContentPackStore store,
    required ContentPackInstaller installer,
    this.timeout = const Duration(seconds: 30),
  }) : _client = client,
       _files = files,
       _store = store,
       _installer = installer;

  final http.Client _client;
  final FileStore _files;
  final ContentPackStore _store;
  final ContentPackInstaller _installer;
  final Duration timeout;

  /// Updates in progress, by pack id.
  final _running = <String, Future<bool>>{};

  static final _newer = RegExp(r'new version \(v(\d+(?:\.\d+)*)\)');
  static final _current = RegExp(r'is up to date');

  /// Reads HadeethEnc's check page (`/en/check/en/v<version>`): its
  /// description says either "There is a new version (v1.26.0) …" or "The
  /// version '1.25.0' … is up to date".
  static UpdateCheck parseCheckPage(String html) {
    final newer = _newer.firstMatch(html)?.group(1);
    if (newer != null) return (status: UpdateStatus.available, latest: newer);
    if (_current.hasMatch(html)) {
      return (status: UpdateStatus.upToDate, latest: null);
    }
    return (status: UpdateStatus.unknown, latest: null);
  }

  /// Asks the source whether [pack] is current and records the answer.
  Future<UpdateCheck> check(InstalledPack pack) async {
    final url = pack.updateCheckUrl;
    if (url == null) return (status: UpdateStatus.unknown, latest: null);
    final res = await _client.get(Uri.parse(url)).timeout(timeout);
    if (res.statusCode != 200) {
      throw http.ClientException('HTTP ${res.statusCode}', Uri.parse(url));
    }
    final result = parseCheckPage(res.body);
    if (result.status != UpdateStatus.unknown) {
      await _store.markChecked(pack.id, latestVersion: result.latest);
    }
    return result;
  }

  /// Downloads [version] of [pack] beside its file, imports it, and only
  /// then replaces the installed file: a bad download or a failed import
  /// leaves the installed version and its file as they were. Returns whether
  /// the update was installed; a failure is shown through the installer's
  /// progress. A download kept from a failed import is reused, so its
  /// category fetch continues instead of starting again. A second call for
  /// the same pack while one runs returns the running update: two at once
  /// would write the same files.
  Future<bool> update(CatalogPack pack, String version) =>
      _running[pack.id] ??= _update(pack, version).whenComplete(() {
        // A block, not `=> remove(...)`, which would return this future.
        _running.remove(pack.id);
      });

  Future<bool> _update(CatalogPack pack, String version) async {
    final template = pack.updateUrlTemplate;
    if (template == null) throw StateError('${pack.id} has no update URL');
    final url = Uri.parse(template.replaceAll('{version}', version));
    final target = DownloadService.pathFor(pack, pack.files.single);
    final part = '$target.update';
    try {
      if (!await _holds(pack, part, version)) {
        await _files.delete(part);
        await _files.delete('$part.categories');
        await _download(url, part);
        if (!await _holds(pack, part, version)) {
          await _files.delete(part);
          throw FormatException(
            '${url.host} did not send version $version of ${pack.title}',
          );
        }
      }
    } catch (e) {
      _installer.reportFailure(pack.id, e);
      return false;
    }
    final result = await _installer.install(pack, part);
    if (result.phase != InstallPhase.done) return false;
    await _files.rename(part, target);
    return true;
  }

  /// Streams [url] to `<part>.part` and renames it to [part] once the whole
  /// body arrived, so [part] is never a truncated file ([update] runs one
  /// download per pack at a time).
  Future<void> _download(Uri url, String part) async {
    final res = await _client.send(http.Request('GET', url)).timeout(timeout);
    if (res.statusCode != 200) {
      throw http.ClientException('HTTP ${res.statusCode}', url);
    }
    await _files.delete('$part.part');
    final sink = await _files.openAppend('$part.part');
    try {
      await for (final chunk in res.stream.timeout(timeout)) {
        sink.add(chunk);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    await _files.rename('$part.part', part);
  }

  /// Whether the file at [path] exists and says it is [version] of [pack].
  /// Only HadeethEnc's CSV names its version (and only it has updates).
  Future<bool> _holds(CatalogPack pack, String path, String version) async {
    if (!await _files.exists(path)) return false;
    if (pack.format != PackFormat.hadeethencCsv) return false;
    final head = <int>[];
    await for (final chunk in _files.openRead(path)) {
      head.addAll(chunk);
      if (head.length >= 4000) break;
    }
    return HadeethEncParser.versionOf(
          utf8.decode(head, allowMalformed: true),
        ) ==
        version;
  }
}
