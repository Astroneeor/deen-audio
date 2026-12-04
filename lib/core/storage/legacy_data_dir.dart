import 'dart:io';

import 'package:path/path.dart' as p;

/// v0.1.0 shipped with the Flutter template's identifiers, which decide
/// where the app-support folder is:
///
/// - Windows: `%APPDATA%\com.example\deen_audio`, now
///   `%APPDATA%\Deen Audio\Deen Audio` (CompanyName\ProductName in
///   windows/runner/Runner.rc).
/// - Linux: `~/.local/share/com.example.deen_audio`, now
///   `~/.local/share/dev.neeorlab.deen_audio` (APPLICATION_ID in
///   linux/CMakeLists.txt).
///
/// Returns the old folder for the app-support folder in use now, or null
/// where nothing moved (macOS, or an unexpected layout).
String? legacyDataDirFor(
  String current, {
  required bool windows,
  required bool linux,
}) {
  if (windows) {
    final appData = p.windows.dirname(p.windows.dirname(current));
    final old = p.windows.join(appData, 'com.example', 'deen_audio');
    return p.windows.equals(old, current) ? null : old;
  }
  if (linux) {
    final old = p.posix.join(p.posix.dirname(current), 'com.example.deen_audio');
    return p.posix.equals(old, current) ? null : old;
  }
  return null;
}

/// Where [path], saved while the data folder was [from], is now that the
/// folder is [to]. Paths outside [from] come back unchanged.
String pathAfterMove(
  String path, {
  required String from,
  required String to,
  required bool windows,
}) {
  final ctx = windows ? p.windows : p.posix;
  if (!ctx.isWithin(from, path)) return path;
  return ctx.join(to, ctx.relative(path, from: from));
}

/// [pathAfterMove] for this platform and the app-support folder [current]:
/// maps a path under v0.1.0's data folder to the same file under [current].
/// The saved playback session holds such paths for downloaded recitations.
String Function(String path) legacyPathRelocator(Directory current) {
  final legacy = legacyDataDirFor(
    current.path,
    windows: Platform.isWindows,
    linux: Platform.isLinux,
  );
  if (legacy == null) return (path) => path;
  return (path) => pathAfterMove(
    path,
    from: legacy,
    to: current.path,
    windows: Platform.isWindows,
  );
}

/// The old data folder exists but could not be put in place. Starting anyway
/// would open an empty database and look like data loss, so startup stops
/// and shows this instead.
class LegacyDataMoveException implements Exception {
  const LegacyDataMoveException(this.from, this.to, this.reason);

  final String from;
  final String to;
  final String reason;

  @override
  String toString() =>
      'Your Deen Audio data is still in the folder used by version 0.1.0 '
      'and could not be moved.\n'
      'From: $from\nTo: $to\n$reason\n'
      'Close every copy of Deen Audio (check the system tray), then start '
      'it again. You can also move the folder yourself.';
}

/// Moves the old data folder [from] to [to] with a rename, so nothing is
/// copied. If [from] is a symbolic link, the link itself is moved and keeps
/// pointing at the same place.
///
/// Does nothing (returns false) when [from] does not exist or [to] already
/// holds a database. [to] may exist as long as it is empty or holds only the
/// log folder (path_provider creates it empty).
Future<bool> moveLegacyDataDir({
  required String from,
  required String to,
  String databaseName = 'deen_audio.sqlite',
  String logFolderName = 'logs',
}) async {
  final kind = await FileSystemEntity.type(from, followLinks: false);
  if (kind == FileSystemEntityType.notFound) return false;
  if (await File(p.join(to, databaseName)).exists()) return false;

  try {
    final target = Directory(to);
    final targetKind = await FileSystemEntity.type(to, followLinks: false);
    if (targetKind == FileSystemEntityType.directory) {
      final entries = await target.list(followLinks: false).toList();
      final others = entries.where((e) => p.basename(e.path) != logFolderName);
      if (others.isNotEmpty) {
        throw LegacyDataMoveException(
          from,
          to,
          'The new folder already has files in it (${others.length}).',
        );
      }
      await target.delete(recursive: true);
    } else if (targetKind != FileSystemEntityType.notFound) {
      throw LegacyDataMoveException(from, to, 'The new path is not a folder.');
    } else {
      await target.parent.create(recursive: true);
    }
    if (kind == FileSystemEntityType.link) {
      await Link(from).rename(to);
    } else {
      await Directory(from).rename(to);
    }
    return true;
  } on FileSystemException catch (e) {
    throw LegacyDataMoveException(
      from,
      to,
      e.osError?.message ?? e.message,
    );
  }
}

/// Run once at startup, before the database opens: puts v0.1.0's data
/// folder where this version looks for it ([current], the app-support
/// folder). Returns the problem instead of throwing, so the caller can still
/// start logging before it shows the error.
Future<LegacyDataMoveException?> adoptLegacyDataDir(Directory current) async {
  final legacy = legacyDataDirFor(
    current.path,
    windows: Platform.isWindows,
    linux: Platform.isLinux,
  );
  if (legacy == null) return null;
  try {
    final moved = await moveLegacyDataDir(from: legacy, to: current.path);
    if (moved && Platform.isWindows) {
      // %APPDATA%\com.example is ours alone; remove it once it is empty.
      try {
        await Directory(p.dirname(legacy)).delete();
      } on FileSystemException {
        // Not empty or in use: leave it.
      }
    }
    return null;
  } on LegacyDataMoveException catch (e) {
    return e;
  }
}
