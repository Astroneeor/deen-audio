// The desktop half of the platform seam. main.dart imports this file, or
// platform_web.dart in a browser, through a conditional import; both expose
// the same functions. Nothing else should import either.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/connection/native_connection.dart';
import '../logging/app_log.dart';
import '../logging/file_log_sink.dart';
import '../storage/file_store.dart';
import '../storage/io_file_store.dart';
import '../storage/legacy_data_dir.dart';
import 'platform_capabilities.dart';
import 'web_host.dart';

/// Registers the libmpv backend of just_audio (Linux, Windows).
export '../audio/audio_handler.dart' show initAudioBackend;

/// `deen_audio.sqlite` in the app-support directory.
QueryExecutor openPlatformConnection() => openNativeConnection();

/// App-owned files, rooted in the app-support directory.
Future<FileStore> openPlatformFileStore() async =>
    IoFileStore(await getApplicationSupportDirectory());

/// Full path of the database file.
Future<String?> platformDatabasePath() async {
  final dir = await getApplicationSupportDirectory();
  return p.join(dir.path, databaseFileName);
}

/// Nothing to report: the database is a plain file.
Future<DatabaseStorage?> platformDatabaseStorage() async => null;

/// Not in a browser.
WebHost platformWebHost() => WebHost.none;

/// Desktop has no location service in this app: the city list is used.
Future<DevicePosition?> platformCurrentPosition() async => null;

/// Moves v0.1.0's data folder into place, then starts the log file in the
/// app-support folder (in the temp folder when that one cannot be found or
/// written). Must run before the database is opened: the move is what puts
/// the database where [openPlatformConnection] looks for it. Never throws: a
/// failed move is returned for the startup error screen, and the log drops
/// everything only if no folder is usable.
Future<(AppLog, Object?)> startPlatformLog() async {
  Directory? dir;
  Object? moveError;
  Object? failure;
  try {
    dir = await getApplicationSupportDirectory();
    moveError = await adoptLegacyDataDir(dir);
  } catch (e) {
    failure = e;
  }
  try {
    final log = startFileLog(dir)..install();
    log.info(
      'startup: Deen Audio on ${Platform.operatingSystem} '
      '(${Platform.operatingSystemVersion})',
    );
    if (failure != null) log.error('startup: app-support folder', failure);
    return (log, moveError);
  } catch (_) {
    return (AppLog.none, moveError);
  }
}

/// Maps a path saved by v0.1.0 (under the data folder it used) to where the
/// move put it. Downloaded tracks in a saved session need this.
Future<String Function(String path)> platformPathRelocator() async {
  try {
    return legacyPathRelocator(await getApplicationSupportDirectory());
  } catch (_) {
    return (String path) => path;
  }
}

/// Opens [folder] in the system file manager; false if that failed.
Future<bool> openPlatformFolder(String folder) =>
    openFolderInFileManager(folder);
