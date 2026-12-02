import 'dart:async';

import 'package:http/http.dart' as http;

import '../../../core/models/content_pack.dart';
import '../../../core/storage/file_store.dart';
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

  /// Downloads [version] of [pack] over its file and imports it.
  Future<void> update(CatalogPack pack, String version) async {
    final template = pack.updateUrlTemplate;
    if (template == null) throw StateError('${pack.id} has no update URL');
    final url = Uri.parse(template.replaceAll('{version}', version));
    final target = DownloadService.pathFor(pack, pack.files.single);
    final part = '$target.update';
    await _files.delete(part);
    final res = await _client.send(http.Request('GET', url)).timeout(timeout);
    if (res.statusCode != 200) {
      throw http.ClientException('HTTP ${res.statusCode}', url);
    }
    final sink = await _files.openAppend(part);
    try {
      await for (final chunk in res.stream.timeout(timeout)) {
        sink.add(chunk);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    await _files.rename(part, target);
    await _installer.install(pack, target);
  }
}
