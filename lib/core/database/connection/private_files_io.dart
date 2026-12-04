import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'native_connection.dart' show databaseFileName;

/// Runs a program; replaceable in tests.
typedef ProcessRunner = Future<ProcessResult> Function(
    String executable, List<String> arguments);

/// Makes the database file at [databasePath], its SQLite side files
/// (`-wal`, `-shm`, `-journal`) and its folder readable by the owner only
/// (files 0600, folder 0700) on Linux and macOS.
///
/// The database holds the sync session (a refresh token) when the user is
/// signed in, plus reading history and the prayer location. A new file gets
/// the umask default, usually readable by other accounts on the computer.
/// SQLite creates side files with the mode of the main file, so later ones
/// stay private too.
///
/// This only shuts out OTHER accounts on a shared computer. It does nothing
/// against programs running as the same user or against a copy of the file
/// (backup, synced home folder): see docs/sync-readiness.md.
///
/// Windows keeps app data inside the user's profile, which other accounts
/// cannot read by default, so nothing is done there. Never throws.
Future<void> restrictDatabaseFiles(
  String databasePath, {
  ProcessRunner run = Process.run,
  bool? posix,
}) async {
  if (!(posix ?? (Platform.isLinux || Platform.isMacOS))) return;
  try {
    final files = [
      for (final suffix in const ['', '-wal', '-shm', '-journal'])
        if (File('$databasePath$suffix').existsSync()) '$databasePath$suffix',
    ];
    if (files.isNotEmpty) await run('chmod', ['600', ...files]);
    final dir = p.dirname(databasePath);
    if (Directory(dir).existsSync()) await run('chmod', ['700', dir]);
  } catch (e) {
    debugPrint('Could not restrict the database files: $e');
  }
}

Future<void>? _appDatabase;

/// [restrictDatabaseFiles] for the app's own database, once per run. Call
/// it after the database is opened and before a session is stored.
Future<void> restrictAppDatabaseFiles() => _appDatabase ??= () async {
      try {
        final dir = await getApplicationSupportDirectory();
        await restrictDatabaseFiles(p.join(dir.path, databaseFileName));
      } catch (e) {
        debugPrint('Could not restrict the database files: $e');
      }
    }();
