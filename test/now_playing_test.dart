import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/models/ayah.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/core/theme/app_theme.dart';
import 'package:deen_audio/features/now_playing/providers/now_playing_providers.dart';
import 'package:deen_audio/features/now_playing/ui/now_playing_layer.dart';
import 'package:deen_audio/features/now_playing/ui/now_playing_view.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/recitation/providers/playing_recitation_providers.dart';
import 'package:deen_audio/shared/widgets/shell_layers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recording_settings_repository.dart';

final _fatiha = Surah()
  ..number = 1
  ..name = 'ٱلْفَاتِحَة'
  ..englishName = 'Al-Faatiha'
  ..englishNameTranslation = 'The Opening'
  ..numberOfAyahs = 7
  ..revelationType = 'Meccan';

List<Ayah> _ayahs() => [
  for (var i = 1; i <= 7; i++)
    Ayah()
      ..surahNumber = 1
      ..ayahNumber = i
      ..arabicText = 'ayah-$i'
      ..translation = 'meaning-$i',
];

Track _quran() => Track()
  ..title = '1. Al-Faatiha'
  ..artist = 'Mishari Rashid al-Afasy'
  ..type = TrackType.quran
  ..surahNumber = '1'
  ..filePath = '/a/001.mp3';

Track _nasheed() => Track()
  ..title = 'Tala al-Badru Alayna'
  ..artist = 'Maher Zain'
  ..type = TrackType.nasheed
  ..filePath = '/a/n.mp3';

List<Override> _overrides(Track? track, {int? reciting}) => [
  settingsRepositoryProvider.overrideWithValue(RecordingSettingsRepository()),
  currentTrackProvider.overrideWith(
    (ref) => Stream.value(
      track == null
          ? null
          : MediaItem(
              id: track.filePath,
              title: track.title,
              artist: track.artist,
            ),
    ),
  ),
  queueStateProvider.overrideWith(
    (ref) => Stream.value(QueueState(queue: [?track])),
  ),
  surahsProvider.overrideWith((ref) => [_fatiha]),
  playingAyahsProvider.overrideWith((ref) => _ayahs()),
  playingAyahProvider.overrideWithValue(reciting),
];

Future<ProviderContainer> _settled(List<Override> o) async {
  final c = ProviderContainer(overrides: o);
  addTearDown(c.dispose);
  c.listen(nowPlayingProvider, (_, __) {});
  await c.read(currentTrackProvider.future);
  await c.read(queueStateProvider.future);
  await c.read(surahsProvider.future);
  await c.read(playingAyahsProvider.future);
  return c;
}

void main() {
  group('nowPlayingProvider', () {
    test(
      'a recited surah gives the surah and the ayah with neighbours',
      () async {
        final c = await _settled(_overrides(_quran(), reciting: 3));
        final np = c.read(nowPlayingProvider)!;
        expect(np.surah?.number, 1);
        expect(np.artist, 'Mishari Rashid al-Afasy');
        expect(np.follow?.current.ayahNumber, 3);
        expect(np.follow?.previous?.ayahNumber, 2);
        expect(np.follow?.next?.ayahNumber, 4);
        expect(np.follow?.total, 7);
      },
    );

    test('the first ayah has no previous one', () async {
      final c = await _settled(_overrides(_quran(), reciting: 1));
      final f = c.read(nowPlayingProvider)!.follow!;
      expect(f.previous, isNull);
      expect(f.next?.ayahNumber, 2);
    });

    test('without timings there is a surah but no follow-along', () async {
      final c = await _settled(_overrides(_quran()));
      final np = c.read(nowPlayingProvider)!;
      expect(np.surah?.number, 1);
      expect(np.follow, isNull);
    });

    test('a nasheed gives title and artist only', () async {
      final c = await _settled(_overrides(_nasheed()));
      final np = c.read(nowPlayingProvider)!;
      expect(np.title, 'Tala al-Badru Alayna');
      expect(np.artist, 'Maher Zain');
      expect(np.type, TrackType.nasheed);
      expect(np.surah, isNull);
    });

    test('nothing playing gives null', () async {
      final c = await _settled(_overrides(null));
      expect(c.read(nowPlayingProvider), isNull);
    });
  });

  testWidgets('the opener shows now playing; Esc and close hide it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(_quran(), reciting: 3),
        child: MaterialApp(
          theme: AppTheme.layl,
          home: Scaffold(
            body: Column(
              children: [
                const Expanded(child: ShellLayers(child: Text('content'))),
                const NowPlayingOpener(child: Text('track info')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(NowPlayingView.viewKey), findsNothing);

    await tester.tap(find.text('track info'));
    await tester.pumpAndSettle();
    expect(find.byKey(NowPlayingView.viewKey), findsOneWidget);
    expect(find.text('ٱلْفَاتِحَة'), findsOneWidget);
    expect(find.text('ayah-3'), findsOneWidget);
    expect(find.text('MISHARI RASHID AL-AFASY'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(NowPlayingView.viewKey), findsNothing);

    await tester.tap(find.text('track info'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close (Esc)'));
    await tester.pumpAndSettle();
    expect(find.byKey(NowPlayingView.viewKey), findsNothing);
  });

  testWidgets('a nasheed is shown in the same composition', (tester) async {
    tester.view.physicalSize = const Size(1200, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._overrides(_nasheed()),
          nowPlayingOpenProvider.overrideWith((ref) => true),
        ],
        child: MaterialApp(
          theme: AppTheme.manuscript,
          home: const Scaffold(body: NowPlayingLayer(child: SizedBox())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tala al-Badru Alayna'), findsOneWidget);
    expect(find.text('Maher Zain'), findsOneWidget);
    expect(find.text('NASHEED'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The title starts right of the brass strip (34% of the padded width),
    // so it cannot run into a long artist name in the left column.
    final view = tester.getRect(find.byKey(NowPlayingView.viewKey));
    final strip = view.left + 40 + (view.width - 68) * 0.34;
    expect(
      tester.getTopLeft(find.text('Tala al-Badru Alayna')).dx,
      greaterThan(strip),
    );
    expect(tester.getTopRight(find.text('Maher Zain')).dx, lessThan(strip));
  });
}
