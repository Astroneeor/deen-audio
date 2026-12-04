import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database_name.dart';

export 'database_name.dart' show databaseFileName;

/// Opens `deen_audio.sqlite` in the app-support directory on a background
/// isolate, so queries never block the UI thread.
///
/// SQLite itself comes from package:sqlite3's build hook, which puts a
/// prebuilt SQLite library into every desktop build (Linux, Windows, macOS);
/// package:sqlite3 loads it from there automatically.
///
/// The web build opens the database through web_connection.dart instead;
/// lib/core/platform/ picks one of the two with a conditional import.
QueryExecutor openNativeConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, databaseFileName));
    return NativeDatabase.createInBackground(file);
  });
}
