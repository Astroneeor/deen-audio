import 'dart:developer' as developer;
import 'dart:io';

import '../../../core/storage/file_store.dart';

/// Catalog ids of the optional CC0 athan pack (assets/catalog/catalog.json).
const athanPackId = 'athan-commons-cc0';
const athanFileId = 'athan-commons-cc0-beautiful-adhan';

/// Where the alert sounds are on disk.
///
/// - Chime: bundled as an asset; copied once into the app-support folder so
///   every audio backend can play it as a plain file.
/// - Athan: the user's own file if they picked one and it still exists,
///   otherwise the downloaded athan pack, otherwise none (the caller then
///   falls back to the chime).
class AlertSounds {
  AlertSounds({
    required FileStore files,
    required Future<List<int>> Function() loadChime,
    required Future<String?> Function() downloadedAthan,
    required String? Function() customAthan,
    Future<bool> Function(String path)? fileExists,
  })  : _files = files,
        _loadChime = loadChime,
        _downloadedAthan = downloadedAthan,
        _customAthan = customAthan,
        _fileExists = fileExists ?? ((p) => File(p).exists());

  static const chimeRel = 'alerts/chime.wav';

  final FileStore _files;
  final Future<List<int>> Function() _loadChime;

  /// Store-relative path of the downloaded athan, or null if not downloaded.
  final Future<String?> Function() _downloadedAthan;
  final String? Function() _customAthan;
  final Future<bool> Function(String path) _fileExists;

  /// Absolute path of the chime, or null if it could not be written.
  Future<String?> chime() async {
    try {
      final bytes = await _loadChime();
      if (await _files.size(chimeRel) != bytes.length) {
        await _files.delete(chimeRel);
        final sink = await _files.openAppend(chimeRel);
        sink.add(bytes);
        await sink.flush();
        await sink.close();
      }
      return _files.absolute(chimeRel);
    } catch (e) {
      developer.log('Could not prepare the chime', name: 'athan', error: e);
      return null;
    }
  }

  /// Absolute path of the athan to play, or null when there is none.
  Future<String?> athan() async {
    final custom = _customAthan();
    if (custom != null && custom.isNotEmpty && await _fileExists(custom)) {
      return custom;
    }
    final rel = await _downloadedAthan();
    if (rel != null && await _files.exists(rel)) return _files.absolute(rel);
    return null;
  }

  /// Which athan [athan] would play right now.
  Future<AthanSource> source() async {
    final custom = _customAthan();
    if (custom != null && custom.isNotEmpty && await _fileExists(custom)) {
      return AthanSource.custom;
    }
    final rel = await _downloadedAthan();
    if (rel != null && await _files.exists(rel)) return AthanSource.downloaded;
    return AthanSource.none;
  }
}

enum AthanSource { custom, downloaded, none }
