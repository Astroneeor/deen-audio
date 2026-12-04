import 'dart:io';

import 'package:deen_audio/core/storage/legacy_data_dir.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  group('legacyDataDirFor', () {
    test('Windows: %APPDATA%\\com.example\\deen_audio', () {
      expect(
        legacyDataDirFor(
          r'C:\Users\amina\AppData\Roaming\Deen Audio\Deen Audio',
          windows: true,
          linux: false,
        ),
        r'C:\Users\amina\AppData\Roaming\com.example\deen_audio',
      );
    });

    test('Linux: the sibling com.example.deen_audio folder', () {
      expect(
        legacyDataDirFor(
          '/home/amina/.local/share/dev.neeorlab.deen_audio',
          windows: false,
          linux: true,
        ),
        '/home/amina/.local/share/com.example.deen_audio',
      );
    });

    test('nothing to move on macOS or when the folder is the old one', () {
      expect(
        legacyDataDirFor('/Users/a/Library/x', windows: false, linux: false),
        isNull,
      );
      expect(
        legacyDataDirFor(
          '/home/a/.local/share/com.example.deen_audio',
          windows: false,
          linux: true,
        ),
        isNull,
      );
    });
  });

  group('moveLegacyDataDir', () {
    late Directory root;
    late String from;
    late String to;

    setUp(() {
      root = Directory.systemTemp.createTempSync('deen_audio_legacy');
      from = p.join(root.path, 'com.example.deen_audio');
      to = p.join(root.path, 'dev.neeorlab.deen_audio');
    });
    tearDown(() => root.deleteSync(recursive: true));

    void seedOld(String dir) {
      File(p.join(dir, 'deen_audio.sqlite'))
        ..createSync(recursive: true)
        ..writeAsStringSync('old database');
      File(p.join(dir, 'downloads', 'alafasy', '001.mp3'))
        ..createSync(recursive: true)
        ..writeAsStringSync('audio');
    }

    test('does nothing when there is no old folder', () async {
      Directory(to).createSync();
      expect(await moveLegacyDataDir(from: from, to: to), isFalse);
      expect(Directory(to).existsSync(), isTrue);
    });

    test('moves the old folder when the new one is missing', () async {
      seedOld(from);
      expect(await moveLegacyDataDir(from: from, to: to), isTrue);
      expect(Directory(from).existsSync(), isFalse);
      expect(
        File(p.join(to, 'deen_audio.sqlite')).readAsStringSync(),
        'old database',
      );
      expect(
        File(p.join(to, 'downloads', 'alafasy', '001.mp3')).existsSync(),
        isTrue,
      );
    });

    test('moves into the empty folder path_provider created', () async {
      seedOld(from);
      Directory(to).createSync();
      expect(await moveLegacyDataDir(from: from, to: to), isTrue);
      expect(File(p.join(to, 'deen_audio.sqlite')).existsSync(), isTrue);
    });

    test('a new folder holding only logs does not block the move', () async {
      seedOld(from);
      File(p.join(to, 'logs', 'deen_audio.log')).createSync(recursive: true);
      expect(await moveLegacyDataDir(from: from, to: to), isTrue);
      expect(File(p.join(to, 'deen_audio.sqlite')).existsSync(), isTrue);
    });

    test('never touches a new folder that already has a database', () async {
      seedOld(from);
      File(p.join(to, 'deen_audio.sqlite'))
        ..createSync(recursive: true)
        ..writeAsStringSync('new database');

      expect(await moveLegacyDataDir(from: from, to: to), isFalse);

      expect(
        File(p.join(to, 'deen_audio.sqlite')).readAsStringSync(),
        'new database',
      );
      expect(
        File(p.join(from, 'deen_audio.sqlite')).readAsStringSync(),
        'old database',
      );
    });

    test('stops with a clear error rather than overwrite other files', () async {
      seedOld(from);
      File(p.join(to, 'something.txt')).createSync(recursive: true);

      await expectLater(
        moveLegacyDataDir(from: from, to: to),
        throwsA(
          isA<LegacyDataMoveException>()
              .having((e) => '$e', 'message', contains(from))
              .having((e) => '$e', 'message', contains(to)),
        ),
      );
      expect(File(p.join(from, 'deen_audio.sqlite')).existsSync(), isTrue);
      expect(File(p.join(to, 'something.txt')).existsSync(), isTrue);
    });

    test('a symlinked old folder: the link itself moves, nothing is copied', () async {
      final real = p.join(root.path, 'elsewhere', 'data');
      seedOld(real);
      Link(from).createSync(real);
      Directory(to).createSync();

      expect(await moveLegacyDataDir(from: from, to: to), isTrue);

      expect(
        FileSystemEntity.typeSync(from, followLinks: false),
        FileSystemEntityType.notFound,
      );
      expect(
        FileSystemEntity.typeSync(to, followLinks: false),
        FileSystemEntityType.link,
      );
      expect(Link(to).targetSync(), real);
      // Still one copy, in the place the link points at.
      expect(
        File(p.join(real, 'deen_audio.sqlite')).readAsStringSync(),
        'old database',
      );
      expect(File(p.join(to, 'deen_audio.sqlite')).existsSync(), isTrue);
    }, skip: Platform.isWindows ? 'symlinks need privileges' : false);

    test('adoptLegacyDataDir finds the old folder next to the new one', () async {
      seedOld(from);
      Directory(to).createSync();

      expect(await adoptLegacyDataDir(Directory(to)), isNull);
      expect(File(p.join(to, 'deen_audio.sqlite')).existsSync(), isTrue);
      expect(Directory(from).existsSync(), isFalse);
      // The second start has nothing left to do.
      expect(await adoptLegacyDataDir(Directory(to)), isNull);
    }, skip: Platform.isLinux ? false : 'uses the Linux folder layout');

    test('adoptLegacyDataDir returns the problem instead of throwing', () async {
      seedOld(from);
      File(p.join(to, 'something.txt')).createSync(recursive: true);

      final problem = await adoptLegacyDataDir(Directory(to));

      expect(problem, isA<LegacyDataMoveException>());
      expect('$problem', contains('could not be moved'));
    }, skip: Platform.isLinux ? false : 'uses the Linux folder layout');

    test('a dangling old link is moved too, not followed', () async {
      Link(from).createSync(p.join(root.path, 'unmounted', 'data'));
      expect(await moveLegacyDataDir(from: from, to: to), isTrue);
      expect(
        FileSystemEntity.typeSync(to, followLinks: false),
        FileSystemEntityType.link,
      );
    }, skip: Platform.isWindows ? 'symlinks need privileges' : false);
  });

  group('pathAfterMove', () {
    test('Linux: a file under the old folder is found in the new one', () {
      expect(
        pathAfterMove(
          '/home/a/.local/share/com.example.deen_audio/downloads/r/001.mp3',
          from: '/home/a/.local/share/com.example.deen_audio',
          to: '/home/a/.local/share/dev.neeorlab.deen_audio',
          windows: false,
        ),
        '/home/a/.local/share/dev.neeorlab.deen_audio/downloads/r/001.mp3',
      );
    });

    test('Windows: drive and folder case do not matter', () {
      expect(
        pathAfterMove(
          r'c:\Users\a\AppData\Roaming\COM.example\deen_audio\downloads\r\001.mp3',
          from: r'C:\Users\a\AppData\Roaming\com.example\deen_audio',
          to: r'C:\Users\a\AppData\Roaming\Deen Audio\Deen Audio',
          windows: true,
        ),
        r'C:\Users\a\AppData\Roaming\Deen Audio\Deen Audio\downloads\r\001.mp3',
      );
    });

    test('paths outside the old folder are left alone', () {
      for (final path in [
        '/home/a/HalalAudio/Quran/001.mp3',
        '/home/a/.local/share/com.example.deen_audio_other/001.mp3',
        '/home/a/.local/share/com.example.deen_audio',
      ]) {
        expect(
          pathAfterMove(
            path,
            from: '/home/a/.local/share/com.example.deen_audio',
            to: '/home/a/.local/share/dev.neeorlab.deen_audio',
            windows: false,
          ),
          path,
        );
      }
    });
  });
}
