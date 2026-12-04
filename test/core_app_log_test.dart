import 'dart:io';

import 'package:deen_audio/core/logging/app_log.dart';
import 'package:deen_audio/core/logging/file_log_sink.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

class _MemorySink implements LogSink {
  final lines = <String>[];
  @override
  void write(String line) => lines.add(line);
}

void main() {
  group('AppLog', () {
    late _MemorySink sink;
    late AppLog log;

    setUp(() {
      sink = _MemorySink();
      log = AppLog(
        sink,
        homeFolders: const ['/home/amina'],
        now: () => DateTime.utc(2026, 12, 4, 5, 30),
      );
    });
    tearDown(() => log.uninstall());

    test('writes one timestamped line per message', () {
      log.info('startup: database open');
      log.warn('No system tray host');
      expect(sink.lines, [
        '2026-12-04T05:30:00.000Z I startup: database open',
        '2026-12-04T05:30:00.000Z W No system tray host',
      ]);
    });

    test('errors carry what was being done, the error and the stack', () {
      log.error('startup: database', StateError('locked'), StackTrace.current);
      expect(sink.lines.single, contains(' E startup: database: Bad state'));
      expect(sink.lines.single, contains('core_app_log_test.dart'));
    });

    test('captures debugPrint, Flutter errors and uncaught errors', () {
      final printed = <String?>[];
      final before = debugPrint;
      debugPrint = (String? m, {int? wrapWidth}) => printed.add(m);
      addTearDown(() => debugPrint = before);
      final flutterBefore = FlutterError.onError;
      FlutterError.onError = (_) {};
      addTearDown(() => FlutterError.onError = flutterBefore);
      final platformBefore = PlatformDispatcher.instance.onError;
      PlatformDispatcher.instance.onError = null;
      addTearDown(() => PlatformDispatcher.instance.onError = platformBefore);

      log.install();
      debugPrint('Audio backend unavailable: libmpv.so.2 not found');
      FlutterError.reportError(
        FlutterErrorDetails(exception: Exception('build failed')),
      );
      final handled = PlatformDispatcher.instance.onError!(
        Exception('async failure'),
        StackTrace.empty,
      );

      expect(handled, isFalse, reason: 'the engine still reports it');
      expect(sink.lines, hasLength(3));
      expect(sink.lines[0], endsWith('I Audio backend unavailable: libmpv.so.2 not found'));
      expect(sink.lines[1], contains('E Flutter error: Exception: build failed'));
      expect(sink.lines[2], contains('E Uncaught error: Exception: async failure'));
      expect(printed, ['Audio backend unavailable: libmpv.so.2 not found'],
          reason: 'still reaches the console');

      log.uninstall();
      debugPrint('after');
      expect(sink.lines, hasLength(3));
    });

    test('very long messages are cut', () {
      log.info('x' * 20000);
      expect(sink.lines.single.length, lessThan(AppLog.maxLineLength + 100));
    });

    test('AppLog.none drops everything and installs nothing', () {
      final before = debugPrint;
      AppLog.none
        ..install()
        ..info('ignored');
      expect(identical(debugPrint, before), isTrue);
      expect(AppLog.none.folder, isNull);
    });
  });

  group('redact (no personal data in the log)', () {
    test('home folder and account name', () {
      expect(
        AppLog.redact(
          'Cannot read folder "/home/amina/HalalAudio/Quran"',
          homeFolders: const ['/home/amina'],
        ),
        'Cannot read folder "~/HalalAudio/Quran"',
      );
      expect(
        AppLog.redact(
          r'PathNotFoundException: C:\Users\Amina Y\AppData\Roaming\Deen Audio\x',
          homeFolders: const [r'C:\Users\Amina Y'],
        ),
        r'PathNotFoundException: ~\AppData\Roaming\Deen Audio\x',
      );
      // Another user's folder, not known from the environment.
      expect(
        AppLog.redact('open /home/yusuf/Music/a.mp3 failed'),
        'open /home/<user>/Music/a.mp3 failed',
      );
      expect(
        AppLog.redact(r'open D:\Users\yusuf\Music\a.mp3 failed'),
        r'open D:\Users\<user>\Music\a.mp3 failed',
      );
      expect(
        AppLog.redact('file:///C:/Users/yusuf/Music/a.mp3'),
        'file:///C:/Users/<user>/Music/a.mp3',
      );
    });

    test('e-mail addresses and sign-in tokens', () {
      expect(
        AppLog.redact('Sign-in failed for amina.y+quran@example.org (429)'),
        'Sign-in failed for <email> (429)',
      );
      const jwt =
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.dBjftJeZ4CVPmB92K27uhbUJU1p1r_wW1gFWFOEjXk';
      expect(AppLog.redact('refresh failed: $jwt'), 'refresh failed: <token>');
      expect(
        AppLog.redact('Authorization: Bearer sbp_0123456789abcdef0123'),
        'Authorization: Bearer <token>',
      );
    });

    // PRIVACY.md, README.md and SECURITY.md say exactly this; if redaction
    // gets stronger, update those three files.
    test('file names, paths outside the home folder and streamed addresses '
        'stay', () {
      expect(
        AppLog.redact(
          'Could not load /home/amina/HalalAudio/Quran/Alafasy/036.mp3: x',
          homeFolders: const ['/home/amina'],
        ),
        'Could not load ~/HalalAudio/Quran/Alafasy/036.mp3: x',
      );
      const outside = r'Could not load E:\Audio\Nasheeds\track one.mp3: x';
      expect(AppLog.redact(outside), outside);
      const mounted = 'Could not load /mnt/media/Quran/002.mp3: x';
      expect(AppLog.redact(mounted), mounted);
      const stream =
          'Could not load https://download.quranicaudio.com/quran/'
          'mishaari_raashid_al_3afaasee/036.mp3: x';
      expect(AppLog.redact(stream), stream);
    });

    test('ordinary diagnostics are left alone', () {
      const line = 'startup: first frame (linux, audio backend ok)';
      expect(AppLog.redact(line), line);
    });
  });

  group('FileLogSink', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('deen_audio_log'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('appends lines across restarts', () {
      FileLogSink(dir).write('one');
      FileLogSink(dir).write('two');
      expect(File(p.join(dir.path, logFileName)).readAsLinesSync(), ['one', 'two']);
    });

    test('rotates: two files, together never above the limit', () {
      final sink = FileLogSink(dir, maxBytes: 1000);
      for (var i = 0; i < 500; i++) {
        sink.write('line $i ${'.' * 40}');
      }
      final files = dir.listSync().whereType<File>().toList();
      expect(files.map((f) => p.basename(f.path)).toSet(), {
        logFileName,
        '$logFileName.1',
      });
      for (final f in files) {
        expect(f.lengthSync(), lessThanOrEqualTo(1000));
      }
      expect(sink.file.readAsLinesSync().last, startsWith('line 499 '));
      expect(sink.previousFile.readAsLinesSync().first, isNot(startsWith('line 0 ')));
    });

    test('a write failure is swallowed and the next line still lands', () {
      final sink = FileLogSink(dir)..write('one');
      dir.deleteSync(recursive: true);
      sink.write('lost');
      dir.createSync();
      sink.write('two');
      expect(sink.file.readAsLinesSync(), ['two']);
    });

    test('startFileLog falls back when the app-support folder is unknown '
        'or unusable', () {
      final fallback = Directory(p.join(dir.path, 'tmp'));
      final unknown = startFileLog(null, fallback: fallback)..info('one');
      expect(unknown.folder, p.join(fallback.path, logFolderName));

      // A file where the folder should be: the logs folder cannot be made.
      final blocked = File(p.join(dir.path, 'not-a-folder'))..writeAsStringSync('x');
      final log = startFileLog(Directory(blocked.path), fallback: fallback)
        ..info('two');
      expect(log.folder, p.join(fallback.path, logFolderName));
      expect(
        File(p.join(fallback.path, logFolderName, logFileName)).readAsLinesSync(),
        [endsWith('I one'), endsWith('I two')],
      );
    });

    test('startFileLog writes under <app support>/logs', () {
      final log = startFileLog(dir)..info('startup: first frame');
      expect(log.folder, p.join(dir.path, logFolderName));
      final text = File(p.join(dir.path, logFolderName, logFileName)).readAsStringSync();
      expect(text, contains('I startup: first frame'));
    });
  });
}
