// Playback state survives a restart: preferences, the last session (paused,
// at its position) and resume points for long tracks.
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/app/startup_state.dart';
import 'package:deen_audio/core/audio/audio_handler.dart';
import 'package:deen_audio/core/audio/playback_persistence.dart';
import 'package:deen_audio/core/audio/playback_store.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/database/settings_repository.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/core/storage/legacy_data_dir.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/core/sync/sync_stamper.dart';
import 'package:deen_audio/features/settings/providers/settings_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_audio_engine.dart';
import 'support/test_database.dart';

Track _t(int i, {int minutes = 3}) => Track()
  ..id = i
  ..title = 'Surah $i'
  ..artist = 'Reciter'
  ..type = TrackType.quran
  ..surahNumber = '$i'
  ..duration = minutes * 60000
  ..trackKey = 'dl:r-$i'
  ..filePath = '/m/$i.mp3';

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late AppDatabase db;
  late SettingsRepository settings;
  late PlaybackStore store;
  var ids = 0;

  setUp(() {
    db = testDatabase();
    settings = SettingsRepository(
      db,
      SyncStamper(
        session: const LocalAuthSession(deviceId: 'd'),
        newId: () => 'id-${ids++}',
      ),
    );
    store = PlaybackStore(settings, DeviceSettingsRepository(db));
  });
  tearDown(() => db.close());

  /// A fresh app run: new engine, handler and persistence on the same DB.
  Future<(FakeAudioEngine, DeenAudioHandler, PlaybackPersistence)> launch({
    Set<String> missing = const {},
    Completer<void>? loadGate,
    String Function(String path)? relocate,
  }) async {
    final engine = FakeAudioEngine()..loadGate = loadGate;
    final handler = DeenAudioHandler(engine: engine);
    final p = PlaybackPersistence(
      handler,
      store,
      fileExists: (path) => !missing.contains(path),
      relocate: relocate,
    );
    await p.applyPrefs();
    final session = await p.loadSession();
    if (session != null) {
      // As at startup: the file opens in the background.
      final restoring = p.restore(session);
      if (loadGate == null) await restoring;
    }
    p.start();
    return (engine, handler, p);
  }

  test('volume, shuffle, repeat and speed come back', () async {
    final (_, h, p) = await launch();
    await h.setVolume(0.4);
    await h.setRepeatMode(AudioServiceRepeatMode.one);
    await h.setSpeed(1.25);
    await h.setShuffleMode(AudioServiceShuffleMode.all);
    await _settle();
    await p.dispose();

    final (engine, h2, _) = await launch();
    await _settle();
    expect(h2.volume, 0.4);
    expect(engine.volume, 0.4);
    expect(engine.speed, 1.25);
    expect(h2.queueManager.state.repeatMode, RepeatMode.one);
    expect(h2.queueManager.state.shuffleEnabled, isTrue);
  });

  test(
    'the last session is restored paused at its track and position',
    () async {
      final (engine, h, p) = await launch();
      await h.playQueue([_t(1), _t(2), _t(3)], startIndex: 1);
      engine.setPosition(const Duration(seconds: 75));
      await p.flush();
      await p.dispose();

      final (engine2, h2, _) = await launch();
      expect(h2.queueManager.state.queue.map((t) => t.id), [1, 2, 3]);
      expect(h2.queueManager.state.currentIndex, 1);
      expect(h2.mediaItem.value?.title, 'Surah 2');
      expect(engine2.calls, ['load 1 75']);
      expect(engine2.playing, isFalse);
    },
  );

  test('the saved position survives a session that is still opening, or '
      'whose file will not open', () async {
    final (engine, h, p) = await launch();
    await h.playQueue([_t(1), _t(2)], startIndex: 1);
    engine.setPosition(const Duration(seconds: 75));
    await p.flush();
    await p.dispose();

    // Closed again before the file had opened: the 5 s save ran meanwhile.
    final gate = Completer<void>();
    final (_, _, p2) = await launch(loadGate: gate);
    await p2.flush();
    await p2.dispose();
    expect((await store.loadSession())?.position, const Duration(seconds: 75));

    // The file does not open at all this time.
    final engine3 = FakeAudioEngine()..failPaths.add('/m/2.mp3');
    final h3 = DeenAudioHandler(engine: engine3);
    final p3 = PlaybackPersistence(h3, store, fileExists: (_) => true);
    await p3.restore((await p3.loadSession())!);
    p3.start();
    await p3.flush();
    await p3.dispose();
    expect((await store.loadSession())?.position, const Duration(seconds: 75));
  });

  test('a streamed session comes back without touching the network', () async {
    final stream = _t(2)..filePath = 'https://example.com/audio/002.mp3';
    final (engine, h, p) = await launch();
    await h.playQueue([_t(1), stream], startIndex: 1);
    engine.setPosition(const Duration(seconds: 40));
    await p.flush();
    await p.dispose();

    // No file exists at a URL: it must not be dropped as "gone".
    final (engine2, h2, p2) = await launch(missing: {stream.filePath});
    expect(h2.queueManager.state.queue.map((t) => t.id), [1, 2]);
    expect(h2.mediaItem.value?.title, 'Surah 2');
    expect(engine2.calls.where((c) => c.startsWith('load')), isEmpty);
    await p2.flush();
    await h2.play();
    expect(engine2.calls, contains('load 1 40'));
    await p2.dispose();
  });

  test('a shuffled session keeps its played order', () async {
    final (_, h, p) = await launch();
    await h.setShuffleMode(AudioServiceShuffleMode.all);
    await h.playQueue([for (var i = 1; i <= 6; i++) _t(i)], startIndex: 3);
    final played = h.queueManager.state.queue.map((t) => t.id).toList();
    await _settle();
    await p.dispose();

    final (_, h2, _) = await launch();
    expect(h2.queueManager.state.queue.map((t) => t.id), played);
    await h2.setShuffleMode(AudioServiceShuffleMode.none);
    expect(h2.queueManager.state.queue.map((t) => t.id), [1, 2, 3, 4, 5, 6]);
  });

  test('a session saved before the data folder moved is restored from the '
      'new folder', () async {
    const old = '/home/a/.local/share/com.example.deen_audio';
    const now = '/home/a/.local/share/dev.neeorlab.deen_audio';
    Track downloaded(int i) =>
        _t(i)..filePath = '$old/downloads/alafasy/00$i.mp3';

    final (engine, h, p) = await launch();
    await h.playQueue([downloaded(1), _t(2), downloaded(3)], startIndex: 2);
    engine.setPosition(const Duration(seconds: 42));
    await p.flush();
    await p.dispose();

    // v0.1.0's folder was renamed: nothing exists under the old path.
    final (engine2, h2, _) = await launch(
      missing: {'$old/downloads/alafasy/001.mp3', '$old/downloads/alafasy/003.mp3'},
      relocate: (path) =>
          pathAfterMove(path, from: old, to: now, windows: false),
    );
    final queue = h2.queueManager.state.queue;
    expect(queue.map((t) => t.id), [1, 2, 3]);
    expect(queue.map((t) => t.filePath), [
      '$now/downloads/alafasy/001.mp3',
      '/m/2.mp3',
      '$now/downloads/alafasy/003.mp3',
    ]);
    expect(h2.queueManager.state.currentIndex, 2);
    expect(engine2.calls, ['load 2 42']);
  });

  test('a moved path is only used when the file is really there', () async {
    final (_, h, p) = await launch();
    await h.playQueue([_t(1), _t(2)], startIndex: 1);
    await p.flush();
    await p.dispose();

    final (_, h2, _) = await launch(
      missing: {'/m/1.mp3', '/elsewhere/1.mp3'},
      relocate: (path) => path.replaceFirst('/m/', '/elsewhere/'),
    );
    expect(h2.queueManager.state.queue.map((t) => t.filePath), ['/m/2.mp3']);
  });

  test('tracks whose files are gone are dropped from the session', () async {
    final (engine, h, p) = await launch();
    await h.playQueue([_t(1), _t(2), _t(3)], startIndex: 2);
    engine.setPosition(const Duration(seconds: 20));
    await p.flush();
    await p.dispose();

    final (_, h2, _) = await launch(missing: {'/m/1.mp3'});
    expect(h2.queueManager.state.queue.map((t) => t.id), [2, 3]);
    expect(h2.mediaItem.value?.title, 'Surah 3');
  });

  test('a finished queue leaves nothing to restore', () async {
    final (engine, h, p) = await launch();
    await h.playQueue([_t(1)]);
    engine.complete();
    await _settle();
    await _settle();
    await p.dispose();

    final (_, h2, _) = await launch();
    expect(h2.queueManager.state.queue, isEmpty);
  });

  test(
    'a long surah resumes where it was left; a short track does not',
    () async {
      final (engine, h, p) = await launch();
      await h.playQueue([_t(2, minutes: 40)]);
      engine.setPosition(const Duration(minutes: 12));
      await p.flush();
      await h.playQueue([_t(1, minutes: 3)]);
      engine.setPosition(const Duration(minutes: 2));
      await p.flush();
      await p.dispose();

      final (engine2, h2, _) = await launch();
      engine2.calls.clear();
      await h2.playQueue([_t(2, minutes: 40)]);
      expect(engine2.calls.first, 'load 0 720');
      await h2.playQueue([_t(1, minutes: 3)]);
      expect(engine2.calls.where((c) => c.startsWith('load')).last, 'load 0 0');
    },
  );

  test('playing into the last seconds forgets the resume point', () async {
    final (engine, h, p) = await launch();
    await h.playQueue([_t(2, minutes: 40)]);
    engine.setPosition(const Duration(minutes: 12));
    await p.flush();
    engine.setPosition(const Duration(minutes: 39, seconds: 55));
    await p.flush();
    expect(await store.loadResume(), isEmpty);
  });

  test('theme and font size are read before the first frame', () async {
    // Saved through the notifiers, so the keys cannot drift apart.
    await ThemeChoiceNotifier(settings).set(ThemeChoice.manuscript);
    await QuranFontSizeNotifier(settings).set(32);
    final s = await StartupState.read(settings);
    expect(s.theme, ThemeChoice.manuscript);
    expect(s.fontSize, 32.0);

    final n = ThemeChoiceNotifier(settings, initial: s.theme);
    expect(n.state, ThemeChoice.manuscript);
  });
}
