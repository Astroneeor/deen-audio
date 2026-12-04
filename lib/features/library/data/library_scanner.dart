import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/device_settings_repository.dart';
import '../../../core/models/track.dart';
import 'library_repository.dart';

/// Scans a directory tree for audio files and persists them via [LibraryRepository].
///
/// Infers [TrackType] from the top-level sub-folder name:
///   Quran/     → TrackType.quran
///   Adhkar/    → TrackType.adhkar
///   WhiteNoise/ (or Ambient/) → TrackType.whiteNoise
///   Everything else           → TrackType.nasheed
///
/// Artist is the immediate parent folder of the audio file,
/// unless that folder IS the type folder (e.g. Nasheeds/track.mp3 → no artist).
class LibraryScanner {
  final LibraryRepository _repo;
  final DeviceSettingsRepository _settings;

  static const _supportedExtensions = {
    '.mp3',
    '.m4a',
    '.flac',
    '.ogg',
    '.aac',
    '.wav',
    '.opus',
  };
  static const folderSettingKey = 'library.folder';

  /// [windows] is for tests; it defaults to the platform.
  LibraryScanner(this._repo, this._settings, {bool? windows})
    : _windows =
          windows ??
          // Not Platform.isWindows: that throws in a browser.
          (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows);

  final bool _windows;

  // ── Public API ────────────────────────────────────────────────────────────

  /// Opens a native directory picker, scans the chosen folder, saves to DB.
  /// Returns the selected path, or null if the user cancelled.
  Future<String?> pickAndScan() async {
    final picked = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select your HalalAudio folder',
    );
    if (picked == null) return null;
    await scanPath(picked);
    return picked;
  }

  /// Scans a specific directory path and saves to DB.
  ///
  /// Throws [LibraryScanException] — leaving the library untouched — when
  /// [dirPath] itself is missing or unreadable (e.g. an unplugged drive).
  Future<void> scanPath(String dirPath) async {
    // A network share would scan fine and then play nothing: the audio
    // engine turns \\server\share\a.mp3 into a path on the current drive.
    if (_windows && isUncPath(dirPath)) {
      throw const NetworkFolderException();
    }
    final found = await _findTracks(dirPath);
    await _repo.replaceAllTracks(
      found.tracks,
      libraryRoot: dirPath,
      keepUnder: found.unreadable,
    );
    await _settings.write(folderSettingKey, dirPath);
  }

  /// Returns the last successfully scanned folder path (persisted across restarts).
  Future<String?> getLastFolder() async {
    try {
      final value = (await _settings.read(folderSettingKey))?.trim();
      return value == null || value.isEmpty ? null : value;
    } catch (_) {
      return null;
    }
  }

  // ── Scanning ──────────────────────────────────────────────────────────────

  /// Walks the tree under [rootPath] with async I/O (never blocks the UI
  /// isolate). Symlinked folders and files are followed; every real
  /// directory is visited once, so link loops terminate. Sub-folders that
  /// cannot be read are skipped and reported in the result.
  Future<({List<Track> tracks, List<String> unreadable})> _findTracks(
    String rootPath,
  ) async {
    final tracks = <Track>[];
    final unreadable = <String>[];
    final visited = <String>{};
    final pending = <Directory>[Directory(rootPath)];

    while (pending.isNotEmpty) {
      final dir = pending.removeLast();
      try {
        if (!visited.add(await dir.resolveSymbolicLinks())) continue;
        await for (final entity in dir.list(followLinks: true)) {
          if (entity is Directory) {
            pending.add(entity);
          } else if (entity is File) {
            final ext = p.extension(entity.path).toLowerCase();
            if (_supportedExtensions.contains(ext)) {
              tracks.add(_buildTrack(entity.path, rootPath));
            }
          }
          // Remaining case: a dangling link — nothing to import.
        }
      } on FileSystemException catch (e) {
        if (dir.path == rootPath) {
          throw LibraryScanException(
            'Cannot read folder "$rootPath"'
            '${e.osError == null ? '' : ' (${e.osError!.message})'}',
          );
        }
        unreadable.add(dir.path);
      }
    }
    return (tracks: tracks, unreadable: unreadable);
  }

  Track _buildTrack(String filePath, String rootPath) {
    // Make the path relative to root so we can inspect folder segments.
    final relative = p.relative(filePath, from: rootPath);
    final parts = p.split(relative); // e.g. ['Quran', 'Alafasy', '001.mp3']

    final topFolder = parts.isNotEmpty ? parts[0] : '';
    // Artist = the folder directly containing the file, unless it's the type folder.
    final parentFolder = parts.length >= 2 ? parts[parts.length - 2] : '';
    final artist = (parentFolder.isNotEmpty && parentFolder != topFolder)
        ? parentFolder
        : null;

    return Track()
      ..title = p.basenameWithoutExtension(filePath)
      ..artist = artist
      ..type = _inferType(topFolder)
      ..filePath = filePath
      ..duration = 0; // updated when track first plays
  }

  TrackType _inferType(String folderName) {
    final l = folderName.toLowerCase();
    if (l.contains('quran')) return TrackType.quran;
    if (l.contains('adhkar') || l.contains('dhikr') || l.contains('azkar')) {
      return TrackType.adhkar;
    }
    if (l.contains('noise') || l.contains('ambient') || l.contains('white')) {
      return TrackType.whiteNoise;
    }
    return TrackType.nasheed;
  }
}

/// Whether [path] is a Windows network-share (UNC) path such as
/// `\\nas\Music` or `//nas/Music`, including the long form
/// `\\?\UNC\nas\Music`. A long local path (`\\?\C:\...`) is not.
bool isUncPath(String path) {
  final s = path.replaceAll('/', r'\');
  if (!s.startsWith(r'\\')) return false;
  if (s.startsWith(r'\\?\') || s.startsWith(r'\\.\')) {
    return s.substring(4).toUpperCase().startsWith(r'UNC\');
  }
  return true;
}

/// The library folder is a Windows network share. Thrown by a scan, and
/// reported at startup for a share saved by an earlier version, whose
/// tracks are listed but cannot be played.
class NetworkFolderException extends LibraryScanException {
  const NetworkFolderException()
    : super(
        'Network folders (\\\\server\\share) cannot be played from directly. '
        'Map the share to a drive letter in File Explorer (This PC, Map '
        'network drive), then choose that drive as the library folder.',
      );
}

/// Thrown when the library root folder cannot be scanned at all.
class LibraryScanException implements Exception {
  final String message;

  const LibraryScanException(this.message);

  @override
  String toString() => message;
}
