import 'dart:io';

import 'package:deen_audio/core/database/connection/private_files_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

int _mode(String path) => FileStat.statSync(path).mode & 0x1FF; // rwxrwxrwx

void main() {
  late Directory dir;
  late String db;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('deen_private_files');
    db = p.join(dir.path, 'deen_audio.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('the database, its side files and its folder become owner-only',
      () async {
    for (final suffix in ['', '-wal', '-shm']) {
      File('$db$suffix').writeAsStringSync('x');
      Process.runSync('chmod', ['644', '$db$suffix']);
    }
    final other = File(p.join(dir.path, 'other.txt'))..writeAsStringSync('x');
    Process.runSync('chmod', ['644', other.path]);
    Process.runSync('chmod', ['755', dir.path]);

    await restrictDatabaseFiles(db);

    for (final suffix in ['', '-wal', '-shm']) {
      expect(_mode('$db$suffix'), 0x180, reason: '0600 on $suffix');
    }
    expect(_mode(dir.path), 0x1C0, reason: '0700 on the folder');
    expect(_mode(other.path), 0x1A4, reason: 'other files are left alone');
  }, skip: Platform.isWindows ? 'no POSIX permissions' : false);

  test('missing side files are skipped, not passed to chmod', () async {
    File(db).writeAsStringSync('x');
    final calls = <List<String>>[];
    await restrictDatabaseFiles(db, posix: true, run: (exe, args) async {
      calls.add([exe, ...args]);
      return ProcessResult(0, 0, '', '');
    });
    expect(calls, [
      ['chmod', '600', db],
      ['chmod', '700', dir.path],
    ]);
  });

  test('does nothing where there are no POSIX permissions (Windows)',
      () async {
    File(db).writeAsStringSync('x');
    var ran = false;
    await restrictDatabaseFiles(db, posix: false, run: (_, _) async {
      ran = true;
      return ProcessResult(0, 0, '', '');
    });
    expect(ran, isFalse);
  });

  test('a failing chmod never breaks the app', () async {
    File(db).writeAsStringSync('x');
    await restrictDatabaseFiles(db,
        posix: true, run: (_, _) async => throw const OSError('no chmod'));
  });
}
