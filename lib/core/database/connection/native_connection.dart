import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// File name of the database inside the app-support directory. While the app
/// runs a `deen_audio.sqlite-wal` file sits beside it (write-ahead log); a
/// copy or backup of the database must take both, or be made while the app
/// is closed.
const databaseFileName = 'deen_audio.sqlite';

/// The database file is held by another running copy of the app.
/// [toString] is what the startup error screen shows.
class DatabaseInUseException implements Exception {
  const DatabaseInUseException();

  @override
  String toString() =>
      'Deen Audio is already running: another copy of the app has its '
      'database open. Close that copy first (it may be in the system tray), '
      'then start Deen Audio again.';
}

/// Opens `deen_audio.sqlite` in the app-support directory on a background
/// isolate, so queries never block the UI thread.
///
/// SQLite itself comes from package:sqlite3's build hook, which puts a
/// prebuilt SQLite library into every desktop build (Linux, Windows, macOS);
/// package:sqlite3 loads it from there automatically.
///
/// This is the single connection factory: a web implementation would be added
/// beside it (conditional import), not in callers.
QueryExecutor openNativeConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    return openDatabaseFile(File(p.join(dir.path, databaseFileName)));
  });
}

/// Opens the database at [file] the way the app does (see
/// [configureConnection]). Tests use this on a file in a temp directory.
QueryExecutor openDatabaseFile(File file) =>
    NativeDatabase.createInBackground(file, setup: configureConnection);

/// How long opening waits for a copy of the app that is just closing.
const _openWait = Duration(seconds: 2);

/// Run once on every new connection, before any query:
///
/// * `locking_mode = EXCLUSIVE`: this process keeps the file to itself. A
///   second copy of the app cannot open it and fails at startup with
///   [DatabaseInUseException], instead of two processes pausing each other's
///   downloads and failing each other's writes. The lock belongs to the
///   process, so it is gone after a crash.
/// * `journal_mode = WAL` with `synchronous = NORMAL`: a commit appends to
///   the write-ahead log without an fsync each time (playback position is
///   saved every few seconds). A power cut can lose the last commits but
///   never corrupts the file.
void configureConnection(sqlite.Database db) {
  try {
    db.execute('PRAGMA busy_timeout = ${_openWait.inMilliseconds}');
    db.execute('PRAGMA locking_mode = EXCLUSIVE');
    db.execute('PRAGMA journal_mode = WAL');
    db.execute('PRAGMA synchronous = NORMAL');
    // Takes the exclusive lock now, so a second copy fails here and not at
    // some later write.
    db.execute('BEGIN IMMEDIATE');
    db.execute('COMMIT');
  } on sqlite.SqliteException catch (e) {
    // SQLITE_BUSY (5) / SQLITE_LOCKED (6): someone else holds the file.
    if (e.resultCode == 5 || e.resultCode == 6) {
      throw const DatabaseInUseException();
    }
    rethrow;
  }
}
