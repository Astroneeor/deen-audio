// The desktop half of the platform seam. main.dart imports this file, or
// platform_web.dart in a browser, through a conditional import; both expose
// the same functions. Nothing else should import either.
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/connection/native_connection.dart';
import '../storage/file_store.dart';
import '../storage/io_file_store.dart';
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
