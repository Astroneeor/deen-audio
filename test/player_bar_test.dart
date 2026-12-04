// The player bar: buttons that show when they can act, a seek slider that
// holds where it was released, speed and sleep-timer menus.
import 'package:deen_audio/core/audio/audio_handler.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/sleep_timer.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/core/theme/app_theme.dart';
import 'package:deen_audio/features/library/ui/player_bar.dart';
import 'package:deen_audio/features/library/ui/player_bar_overflow.dart';
import 'package:deen_audio/features/library/ui/player_bar_seek.dart';
import 'package:deen_audio/features/library/ui/player_button.dart';
import 'package:deen_audio/shared/widgets/playback_shortcut_actions.dart';
import 'package:deen_audio/shared/widgets/playback_shortcut_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_audio_engine.dart';

Track _t(int i) => Track()
  ..title = 'Surah $i'
  ..artist = 'Reciter'
  ..type = TrackType.quran
  ..filePath = '/m/$i.mp3';

void main() {
  late FakeAudioEngine engine;
  late DeenAudioHandler handler;
  late ProviderContainer container;

  // Built inside each test, so stream deliveries run in the test's zone
  // (widget tests use fake async).
  void init() {
    engine = FakeAudioEngine();
    handler = DeenAudioHandler(engine: engine);
    container = ProviderContainer(
      overrides: [audioHandlerProvider.overrideWithValue(handler)],
    );
    addTearDown(container.dispose);
  }

  Future<void> pump(WidgetTester tester, {double width = 1200}) async {
    tester.view.physicalSize = Size(width, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.night,
          home: const Scaffold(
            body: Align(alignment: Alignment.bottomCenter, child: PlayerBar()),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  PlayerButton button(WidgetTester tester, String tooltip) =>
      tester.widget<PlayerButton>(
        find.byWidgetPredicate(
          (w) => w is PlayerButton && w.tooltip == tooltip,
        ),
      );

  test(
    'the seek hold keeps the released value until the player catches up',
    () {
      final hold = SeekHold()..target = const Duration(seconds: 90);
      expect(
        hold.show(const Duration(seconds: 10)),
        const Duration(seconds: 90),
      );
      expect(
        hold.show(const Duration(seconds: 90)),
        const Duration(seconds: 90),
      );
      expect(hold.target, isNull);
      expect(
        hold.show(const Duration(seconds: 91)),
        const Duration(seconds: 91),
      );
    },
  );

  testWidgets('without a track the transport is disabled', (tester) async {
    init();
    await pump(tester);
    expect(button(tester, 'Play (Space)').onPressed, isNull);
    expect(button(tester, 'Previous (P)').onPressed, isNull);
    expect(button(tester, 'Next (N)').onPressed, isNull);
    expect(find.text('No track playing'), findsOneWidget);
  });

  testWidgets('next is disabled on the last track; play toggles', (
    tester,
  ) async {
    init();
    await handler.playQueue([_t(1), _t(2)], startIndex: 1);
    await pump(tester);
    expect(find.text('Surah 2'), findsOneWidget);
    expect(button(tester, 'Next (N)').onPressed, isNull);
    expect(button(tester, 'Previous (P)').onPressed, isNotNull);

    await tester.tap(find.byTooltip('Pause (Space)'));
    await tester.pumpAndSettle();
    expect(engine.playing, isFalse);
    expect(find.byTooltip('Play (Space)'), findsOneWidget);
  });

  testWidgets('a released seek does not snap back to the old position', (
    tester,
  ) async {
    init();
    engine.setDuration(const Duration(minutes: 10));
    await handler.playQueue([_t(1)]);
    engine.reportSeeks = false;
    await pump(tester);

    final slider = find.byType(Slider).first;
    await tester.tapAt(tester.getCenter(slider));
    await tester.pump();
    expect(engine.calls.last, startsWith('seek '));
    // The engine still reports the old position for a moment.
    engine.setPosition(Duration.zero);
    await tester.pump();
    expect(find.textContaining(RegExp(r'^0(4:5\d|5:0\d)$')), findsOneWidget);
    expect(find.text('00:00'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a track that will not open says so in one line, and the '
      'button offers play again', (tester) async {
    init();
    await pump(tester);
    expect(find.byIcon(Icons.info_outline), findsNothing);

    engine.failPaths.add('/m/1.mp3');
    await handler.playQueue([_t(1)]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.text("Couldn't open Surah 1. The file may have been moved."),
      findsOneWidget,
    );
    expect(button(tester, 'Play (Space)').onPressed, isNotNull);
    expect(find.byIcon(Icons.pause_rounded), findsNothing);

    engine.failPaths.clear();
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.info_outline), findsNothing);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
  });

  testWidgets('speed menu presets set the speed', (tester) async {
    init();
    await handler.playQueue([_t(1)]);
    await pump(tester);
    expect(find.text('1×'), findsOneWidget);
    await tester.tap(find.text('1×'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.5×'));
    await tester.pumpAndSettle();
    expect(engine.speed, 1.5);
    expect(find.text('1.5×'), findsOneWidget);
  });

  testWidgets('the sleep timer shows its time left while running', (
    tester,
  ) async {
    init();
    await handler.playQueue([_t(1)]);
    await pump(tester);
    await tester.tap(find.byTooltip('Sleep timer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 minutes'));
    await tester.pump();
    await tester.pump();
    expect(container.read(sleepTimerProvider).active, isTrue);
    expect(find.textContaining(RegExp(r'^(30:00|29:5\d)$')), findsOneWidget);
    container.read(sleepTimerProvider.notifier).cancel();
    await tester.pump(const Duration(seconds: 2));
  });

  test('narrow extras give way in order: volume, speed, sleep, shuffle', () {
    ExtrasFit fit(double w) => ExtrasFit.forWidth(w, sleepWidth: 37);
    expect(fit(400).all, isTrue);
    expect(fit(400).slider, ExtrasFit.sliderMax);
    // The slider shrinks before it goes.
    expect(fit(300).slider, inInclusiveRange(ExtrasFit.sliderMin, 83));
    expect(fit(270).slider, 0);
    expect(fit(270).speed, isTrue);
    expect(fit(230).speed, isFalse);
    expect(fit(230).sleep, isTrue);
    expect(fit(180).sleep, isFalse);
    expect(fit(180).shuffleRepeat, isTrue);
    expect(fit(120).shuffleRepeat, isFalse);
    // A running timer's label takes room, so speed goes sooner.
    expect(ExtrasFit.forWidth(270, sleepWidth: 80).speed, isFalse);
  });

  testWidgets('at the minimum window width the bar fits; the rest is in '
      'the More menu', (tester) async {
    init();
    await handler.playQueue([_t(1), _t(2)]);
    container
        .read(sleepTimerProvider.notifier)
        .start(const Duration(minutes: 30));
    await pump(tester, width: 880);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(PlayerVolumeSlider), findsNothing);
    expect(find.byTooltip('Mute (M)'), findsOneWidget);
    expect(find.byTooltip('Queue'), findsOneWidget);

    await tester.tap(find.byTooltip('More controls'));
    await tester.pumpAndSettle();
    final volume = find.byType(PlayerVolumeSlider);
    expect(volume, findsOneWidget);
    await tester.tapAt(tester.getRect(volume).centerLeft + const Offset(14, 0));
    await tester.pump();
    expect(engine.volume, lessThan(0.3));

    await tester.tap(find.textContaining('Speed · 1×'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.5×'));
    await tester.pumpAndSettle();
    expect(engine.speed, 1.5);
    container.read(sleepTimerProvider.notifier).cancel();
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('a very narrow bar keeps queue and mute; shuffle and the '
      'sleep timer work from the menu', (tester) async {
    init();
    await handler.playQueue([_t(1), _t(2)]);
    await pump(tester, width: 520);
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Queue'), findsOneWidget);
    expect(find.byTooltip('Sleep timer'), findsNothing);

    await tester.tap(find.byTooltip('More controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shuffle'));
    await tester.pumpAndSettle();
    expect(
      container.read(audioPlayerServiceProvider).queueState.shuffleEnabled,
      isTrue,
    );

    await tester.tap(find.byTooltip('More controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sleep timer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15 minutes'));
    await tester.pumpAndSettle();
    expect(container.read(sleepTimerProvider).active, isTrue);
    container.read(sleepTimerProvider.notifier).cancel();
    await tester.pump(const Duration(seconds: 2));
  });

  test('shortcut actions drive the service', () async {
    init();
    final svc = container.read(audioPlayerServiceProvider);
    final run = PlaybackShortcutActions(svc).run;
    await svc.setVolume(0.5);
    run(PlaybackShortcut.volumeUp);
    expect(svc.volume, closeTo(0.55, 1e-9));
    run(PlaybackShortcut.toggleMute);
    expect(svc.volume, 0);
    run(PlaybackShortcut.speedUp);
    await Future<void>.delayed(Duration.zero);
    expect(engine.speed, 1.05);
  });

  testWidgets('the cheat sheet lists the shortcuts', (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.manuscript,
        home: const PlaybackShortcutsSheet(),
      ),
    );
    expect(find.text('Keyboard shortcuts'), findsOneWidget);
    expect(find.text('Mute / unmute'), findsOneWidget);
    expect(find.text('Shift+. / Shift+,'), findsOneWidget);
  });
}
