// The compact (phone) shell: bottom navigation and the More page, the mini
// player, now playing full screen with the queue as a sheet, and the search
// full screen, at three phone sizes in every theme. The screens inside the
// shell are stand-ins here (see lightTabs), so these tests are about the
// shell alone; phone_screens_layout_test.dart pumps the real screens.
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/playback_error.dart';
import 'package:deen_audio/core/platform/platform_capabilities.dart';
import 'package:deen_audio/features/library/ui/player_bar.dart';
import 'package:deen_audio/features/library/ui/player_bar_extras.dart';
import 'package:deen_audio/features/library/ui/player_bar_overflow.dart';
import 'package:deen_audio/features/library/ui/player_button.dart';
import 'package:deen_audio/features/library/ui/queue/queue_panel.dart';
import 'package:deen_audio/features/now_playing/ui/follow_along_pane.dart';
import 'package:deen_audio/features/now_playing/ui/now_playing_view.dart';
import 'package:deen_audio/features/quran/ui/search/quran_search_panel.dart';
import 'package:deen_audio/shared/layout/compact_layout.dart';
import 'package:deen_audio/shared/widgets/compact/compact_mini_player.dart';
import 'package:deen_audio/shared/widgets/compact/compact_nav_bar.dart';
import 'package:deen_audio/shared/widgets/compact/compact_top_bar.dart';
import 'package:deen_audio/shared/widgets/compact/more_page.dart';
import 'package:deen_audio/shared/widgets/nav_items.dart';
import 'package:deen_audio/shared/widgets/playback_shortcut_actions.dart';
import 'package:deen_audio/shared/widgets/sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_render_harness.dart';
import 'support/phone_harness.dart';

Finder _tab(String label) => find.descendant(
  of: find.byType(CompactNavBar),
  matching: find.text(label.toUpperCase()),
);

Finder _title(String text) =>
    find.descendant(of: find.byType(CompactTopBar), matching: find.text(text));

final _nowPlaying = find.byKey(NowPlayingView.viewKey);

/// Now playing's own close button (the mini player under it has the same
/// tooltip while now playing is open, but is out of reach).
final _close = find.byTooltip('Close now playing').hitTestable();

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await settle(tester);
}

/// The phone has no keyboard, and (iOS) no volume the app can set.
final _iosWeb = platformCapabilitiesProvider.overrideWithValue(
  const PlatformCapabilities.web(keyboard: false, volume: false),
);

void main() {
  setUpAll(loadAppFonts);

  for (final theme in renderThemes.keys) {
    for (final size in phoneSizes) {
      group('$theme at ${sizeName(size)}', () {
        testWidgets('every destination, the More page and back', (
          tester,
        ) async {
          final errors = await layoutErrorsOf((e) async {
            await pumpPhone(
              tester,
              AppRoutes.home,
              theme: theme,
              size: size,
              tabs: lightTabs,
            );
            expect(find.byType(Sidebar), findsNothing);
            expect(find.byType(PlayerBar), findsNothing);
            expect(_title('Home'), findsOneWidget);

            for (final item in NavItem.bottomBar) {
              e.step = 'tab ${item.label}';
              await _tap(tester, _tab(item.label));
              expect(_title(item.label), findsOneWidget);
              if (item == NavItem.more) {
                expect(find.byType(MorePage).hitTestable(), findsOneWidget);
              } else {
                expect(lightScreen(item.route), findsOneWidget);
                expect(find.byTooltip('Back'), findsNothing);
              }
            }

            for (final item in NavItem.morePage) {
              e.step = 'more ${item.label}';
              await _tap(
                tester,
                find.descendant(
                  of: find.byType(MorePage),
                  matching: find.text(item.label),
                ),
              );
              expect(lightScreen(item.route), findsOneWidget);
              expect(_title(item.label), findsOneWidget);
              await _tap(tester, find.byTooltip('Back'));
              expect(find.byType(MorePage).hitTestable(), findsOneWidget);
            }
          });
          expect(errors, isEmpty, reason: errors.join('\n'));
        });

        testWidgets('mini player, now playing, the queue sheet and back', (
          tester,
        ) async {
          final errors = await layoutErrorsOf((e) async {
            await pumpPhone(
              tester,
              AppRoutes.home,
              theme: theme,
              size: size,
              tabs: lightTabs,
              rec: RenderRec.reciting,
              np: RenderNp.quran,
              queued: false,
            );
            final mini = find.byType(CompactMiniPlayer);
            expect(tester.getSize(mini).height, CompactMiniPlayer.height);
            expect(
              find.descendant(of: mini, matching: find.text('1. Al-Faatiha')),
              findsOneWidget,
            );
            expect(
              tester.getRect(mini).bottom,
              tester.getRect(find.byType(CompactNavBar)).top,
            );

            e.step = 'now playing';
            await _tap(tester, find.byTooltip('Open now playing'));
            expect(tester.getRect(_nowPlaying), Offset.zero & size);
            // The shell under it is out of reach.
            expect(_tab('Quran').hitTestable(), findsNothing);
            for (final control in [
              'Previous (P)',
              'Pause (Space)',
              'Next (N)',
              'Playback speed (Shift+. / Shift+,)',
              'Sleep timer',
              'Shuffle on (S)',
              'Repeat off (R)',
              'Queue',
              'Mute (M)',
            ]) {
              final button = find.byTooltip(control).hitTestable();
              expect(button, findsOneWidget, reason: control);
              final box = tester.getSize(
                find.ancestor(of: button, matching: find.byType(PlayerButton)),
              );
              expect(
                box.shortestSide,
                greaterThanOrEqualTo(44),
                reason: control,
              );
            }
            expect(find.byType(Slider).hitTestable(), findsNWidgets(2));
            // The surah's name, in the Quran face, right to left, whole.
            final name = tester.widget<Text>(find.text('ٱلْفَاتِحَة').last);
            expect(name.textDirection, TextDirection.rtl);
            // Follow-along where there is room for it under the names.
            expect(
              find.byType(FollowAlongPane),
              size.height >= 740 ? findsOneWidget : findsNothing,
            );

            e.step = 'queue sheet';
            await _tap(tester, find.byTooltip('Queue').hitTestable());
            final sheet = find.ancestor(
              of: find.byType(QueuePanel),
              matching: find.byType(BottomSheet),
            );
            expect(sheet, findsOneWidget);
            expect(tester.getSize(sheet).width, size.width);
            expect(tester.getRect(sheet).bottom, size.height);
            await _tap(tester, find.byTooltip('Close queue'));
            expect(find.byType(QueuePanel), findsNothing);

            e.step = 'queue sheet, system back';
            await _tap(tester, find.byTooltip('Queue').hitTestable());
            expect(find.byType(QueuePanel), findsOneWidget);
            await tester.binding.handlePopRoute();
            await settle(tester);
            expect(find.byType(QueuePanel), findsNothing);
            expect(_nowPlaying, findsOneWidget);
            // Closed for good: the button opens it again.
            expect(find.byTooltip('Queue').hitTestable(), findsOneWidget);

            e.step = 'back to the screen';
            await _tap(tester, _close);
            expect(_nowPlaying, findsNothing);
            expect(lightScreen(AppRoutes.home), findsOneWidget);
          });
          expect(errors, isEmpty, reason: errors.join('\n'));
        });

        testWidgets('search opens full screen and goes back', (tester) async {
          final errors = await layoutErrorsOf((e) async {
            await pumpPhone(
              tester,
              AppRoutes.home,
              theme: theme,
              size: size,
              tabs: lightTabs,
            );
            e.step = 'search';
            await _tap(tester, find.byTooltip('Search'));
            final panel = find.byType(QuranSearchPanel);
            expect(tester.getSize(panel).width, size.width);
            expect(tester.getRect(panel).bottom, size.height);
            expect(_title('Search'), findsOneWidget);
            // Key hints are for keyboards.
            expect(find.text('Esc'), findsNothing);

            e.step = 'search results';
            await tester.enterText(find.byType(TextField), 'mercy');
            await settle(tester);

            e.step = 'search closed';
            await _tap(tester, find.byTooltip('Back'));
            expect(panel, findsNothing);
            expect(lightScreen(AppRoutes.home), findsOneWidget);
          });
          expect(errors, isEmpty, reason: errors.join('\n'));
        });

        testWidgets('bars keep clear of the notch and home indicator, and '
            'everything tappable is at least 44 px', (tester) async {
          final errors = await layoutErrorsOf((e) async {
            await pumpPhone(
              tester,
              AppRoutes.settings,
              theme: theme,
              size: size,
              tabs: lightTabs,
              insets: phoneInsets,
              np: RenderNp.nasheed,
            );
            final safe = Rect.fromLTRB(
              0,
              phoneInsets.top,
              size.width,
              size.height - phoneInsets.bottom,
            );
            bool inside(Finder f) =>
                safe.expandToInclude(tester.getRect(f)) == safe;

            // Their surfaces reach the edges; what is on them does not.
            expect(tester.getRect(find.byType(CompactTopBar)).top, 0);
            expect(
              tester.getRect(find.byType(CompactNavBar)).bottom,
              size.height,
            );
            expect(inside(_title('Settings')), isTrue);
            for (final item in NavItem.bottomBar) {
              expect(inside(_tab(item.label)), isTrue, reason: item.label);
            }

            final targets = [
              ...find.byType(CompactIconButton).evaluate(),
              ...find
                  .descendant(
                    of: find.byType(CompactNavBar),
                    matching: find.byType(InkWell),
                  )
                  .evaluate(),
              ...find
                  .descendant(
                    of: find.byType(CompactMiniPlayer),
                    matching: find.byType(InkWell),
                  )
                  .evaluate(),
            ];
            expect(targets.length, greaterThanOrEqualTo(10));
            for (final t in targets) {
              expect(
                t.size!.shortestSide,
                greaterThanOrEqualTo(compactTapTarget),
                reason: '${t.widget}',
              );
            }

            e.step = 'now playing';
            await _tap(tester, find.byTooltip('Open now playing'));
            expect(inside(_close), isTrue);
            expect(inside(find.byType(PlayerVolumeSlider)), isTrue);
            expect(find.text('Tala al-Badru Alayna').hitTestable(), findsOne);
          });
          expect(errors, isEmpty, reason: errors.join('\n'));
        });
      });
    }
  }

  const phone = Size(390, 844);
  const small = Size(320, 568);

  testWidgets('one breakpoint: 599 px is compact, 600 px is the desktop '
      'layout', (tester) async {
    await pumpPhone(
      tester,
      AppRoutes.home,
      theme: 'night',
      size: const Size(599, 800),
      tabs: lightTabs,
    );
    expect(find.byType(CompactNavBar), findsOneWidget);
    expect(find.byType(Sidebar), findsNothing);

    tester.view.physicalSize = const Size(600, 800);
    await settle(tester);
    expect(find.byType(CompactNavBar), findsNothing);
    expect(find.byType(Sidebar), findsOneWidget);
    expect(find.byType(PlayerBar), findsOneWidget);
  });

  testWidgets('isCompactProvider follows the window', (tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(780, 1688); // 390 x 844
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(isCompactProvider), isTrue);
    tester.view.physicalSize = const Size(2400, 1600);
    await tester.pump();
    expect(container.read(isCompactProvider), isFalse);
    expect(isCompactWidth(599.9), isTrue);
    expect(isCompactWidth(compactBreakpoint), isFalse);
  });

  testWidgets('tabs keep their state: across tabs, and when the window '
      'crosses the breakpoint', (tester) async {
    await pumpPhone(
      tester,
      AppRoutes.home,
      theme: 'night',
      size: phone,
      tabs: lightTabs,
    );
    await _tap(tester, lightScreen(AppRoutes.home));
    expect(find.text('taps 1'), findsOneWidget);

    await _tap(tester, _tab('Quran'));
    expect(find.text('taps 1'), findsNothing);
    await _tap(tester, _tab('Home'));
    expect(find.text('taps 1'), findsOneWidget);

    tester.view.physicalSize = const Size(1000, 700);
    await settle(tester);
    expect(find.byType(Sidebar), findsOneWidget);
    expect(find.text('taps 1'), findsOneWidget);
  });

  testWidgets('Esc closes now playing', (tester) async {
    await pumpPhone(
      tester,
      AppRoutes.home,
      theme: 'night',
      size: phone,
      tabs: lightTabs,
    );
    await _tap(tester, find.byTooltip('Open now playing'));
    expect(_nowPlaying, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(_nowPlaying, findsNothing);
  });

  testWidgets('"?" opens no keyboard cheat sheet in a phone window', (
    tester,
  ) async {
    await pumpPhone(
      tester,
      AppRoutes.home,
      theme: 'night',
      size: phone,
      tabs: lightTabs,
    );
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '?');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await settle(tester);
    expect(find.byType(PlaybackShortcutsSheet), findsNothing);
  });

  testWidgets('nothing loaded: the mini player takes no room', (tester) async {
    await pumpPhone(
      tester,
      AppRoutes.home,
      theme: 'night',
      size: small,
      tabs: lightTabs,
      extra: [currentTrackProvider.overrideWith((ref) => Stream.value(null))],
    );
    expect(tester.getSize(find.byType(CompactMiniPlayer)).height, 0);
    expect(find.byTooltip('Open now playing'), findsNothing);
  });

  testWidgets('a track that will not play says so in one calm line above '
      'the mini player', (tester) async {
    final errors = await layoutErrorsOf((e) async {
      await pumpPhone(
        tester,
        AppRoutes.home,
        theme: 'manuscript',
        size: small,
        tabs: lightTabs,
        extra: [
          playbackErrorProvider.overrideWith(
            (ref) => Stream.value(
              const PlaybackError(
                PlaybackErrorKind.cannotStream,
                title: '36. Yaseen',
                remote: true,
              ),
            ),
          ),
        ],
      );
      await settle(tester);
      final line = find.descendant(
        of: find.byType(CompactMiniPlayer),
        matching: find.byIcon(Icons.info_outline),
      );
      expect(line, findsOneWidget);
      expect(
        tester.getSize(find.byType(CompactMiniPlayer)).height,
        greaterThan(CompactMiniPlayer.height),
      );
      // And in now playing.
      await _tap(tester, find.byTooltip('Open now playing'));
      expect(find.byIcon(Icons.info_outline).hitTestable(), findsOneWidget);
    });
    expect(errors, isEmpty, reason: errors.join('\n'));
  });

  group('where the app cannot set the volume (iOS browsers)', () {
    testWidgets('now playing has no mute and no volume slider, and its '
        'tooltips carry no key hints', (tester) async {
      final errors = await layoutErrorsOf((e) async {
        await pumpPhone(
          tester,
          AppRoutes.home,
          theme: 'night',
          size: small,
          tabs: lightTabs,
          extra: [_iosWeb],
        );
        await _tap(tester, find.byTooltip('Open now playing'));
        expect(find.byType(MuteButton), findsNothing);
        expect(find.byType(PlayerVolumeSlider), findsNothing);
        expect(find.byTooltip('Shuffle on'), findsOneWidget);
        expect(find.byTooltip('Playback speed'), findsOneWidget);
        expect(find.byTooltip('Pause (Space)'), findsNothing);
      });
      expect(errors, isEmpty, reason: errors.join('\n'));
    });

    testWidgets('the desktop player bar has none either, nor has its More '
        'menu', (tester) async {
      await renderApp(
        tester,
        'no volume',
        AppRoutes.home,
        theme: 'night',
        size: const Size(880, 560),
        tabs: lightTabs,
        extra: [
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities.web(keyboard: true, volume: false),
          ),
          ...renderPlayerExtras,
        ],
      );
      expect(find.byType(PlayerBar), findsOneWidget);
      expect(find.byType(MuteButton), findsNothing);
      expect(find.byType(PlayerVolumeSlider), findsNothing);
      final more = find.byTooltip('More controls');
      if (more.evaluate().isNotEmpty) {
        await _tap(tester, more);
        expect(find.byType(PlayerVolumeSlider), findsNothing);
      }
    });

    test('without volume the extras need less room, and give way in the '
        'same order', () {
      ExtrasFit fit(double w) =>
          ExtrasFit.forWidth(w, sleepWidth: 37, volume: false);
      // queue 32 + speed 60 + sleep 41 + shuffle and repeat 64
      expect(fit(197).all, isTrue);
      expect(fit(197).slider, 0);
      expect(fit(197).volume, isFalse);
      expect(fit(196).all, isFalse);
      expect(fit(196).speed, isFalse);
      expect(fit(196).sleep, isTrue);
      expect(fit(150).sleep, isFalse);
      expect(fit(150).shuffleRepeat, isTrue);
      expect(fit(100).shuffleRepeat, isFalse);
      // With volume nothing changed.
      expect(ExtrasFit.forWidth(400, sleepWidth: 37).volume, isTrue);
    });
  });

  testWidgets('the sidebar shows the Ctrl K badge only where a keyboard is '
      'expected', (tester) async {
    await renderApp(
      tester,
      'badge',
      AppRoutes.home,
      theme: 'night',
      tabs: lightTabs,
    );
    expect(find.text('Ctrl K'), findsOneWidget);
  });

  testWidgets('and not on a phone or tablet', (tester) async {
    await renderApp(
      tester,
      'no badge',
      AppRoutes.home,
      theme: 'night',
      tabs: lightTabs,
      extra: [_iosWeb],
    );
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Ctrl K'), findsNothing);
  });
}
