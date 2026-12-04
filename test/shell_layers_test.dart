// The content area's layers in the real shell: the screen, the now-playing
// view over it, the queue panel on top; what closes the now-playing view,
// and the order Esc closes things in.
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/core/desktop/desktop_window.dart';
import 'package:deen_audio/core/desktop/window_geometry.dart';
import 'package:deen_audio/features/library/ui/queue/queue_panel.dart';
import 'package:deen_audio/features/library/ui/queue/queue_panel_host.dart';
import 'package:deen_audio/features/now_playing/ui/now_playing_view.dart';
import 'package:deen_audio/features/quran/ui/ayah_reader_header.dart';
import 'package:deen_audio/features/reading/data/reading_session_tracker.dart';
import 'package:deen_audio/features/reading/providers/reading_providers.dart';
import 'package:deen_audio/shared/widgets/sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:deen_audio/features/hadith/ui/hadith_detail_view.dart';

import 'support/app_render_harness.dart';
import 'support/fake_hadith.dart';

final _nowPlaying = find.byKey(NowPlayingView.viewKey);
final _queue = find.byType(QueuePanel);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _Tracker implements ReadingSessionTracker {
  bool? showing;

  @override
  void show(int surah, int first, int last) => showing = true;

  @override
  void hide() => showing = false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _shell(
  WidgetTester tester,
  String route, {
  Size size = const Size(1200, 760),
  bool nowPlaying = true,
  List<Override> extra = const [],
}) => renderApp(
  tester,
  'layers',
  route,
  theme: 'night',
  size: size,
  extra: extra,
  rec: RenderRec.reciting,
  np: RenderNp.quran,
  after: nowPlaying
      ? () => tester.tap(find.byTooltip('Open now playing'))
      : null,
);

Future<void> _esc(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await _settle(tester);
}

Future<void> _openSearch(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await _settle(tester);
}

void main() {
  setUpAll(loadAppFonts); // real metrics: sizes below depend on them

  testWidgets('at the minimum window height every sidebar entry is in '
      'view', (tester) async {
    await _shell(
      tester,
      AppRoutes.quran,
      size: minimumWindowSize,
      nowPlaying: false,
    );
    final sidebar = find.byType(Sidebar);
    for (final label in ['Search', 'Home', 'Prayer', 'Downloads', 'Settings']) {
      expect(
        find.descendant(of: sidebar, matching: find.text(label)).hitTestable(),
        findsOneWidget,
        reason: label,
      );
    }
  });

  testWidgets('the reader is not credited as read while now playing covers '
      'it, or from another tab', (tester) async {
    final tracker = _Tracker();
    await _shell(
      tester,
      AppRoutes.quran,
      nowPlaying: false,
      extra: [readingTrackerProvider.overrideWithValue(tracker)],
    );
    expect(tracker.showing, isTrue);

    await tester.tap(find.byTooltip('Open now playing'));
    await _settle(tester);
    expect(tracker.showing, isFalse);
    await _esc(tester);
    expect(tracker.showing, isTrue);

    await tester.tap(
      find.descendant(of: find.byType(Sidebar), matching: find.text('Library')),
    );
    await _settle(tester);
    expect(tracker.showing, isFalse);
  });

  testWidgets('choosing the current tab again closes now playing', (
    tester,
  ) async {
    await _shell(tester, AppRoutes.quran);
    expect(_nowPlaying, findsOneWidget);

    await tester.tap(
      find.descendant(of: find.byType(Sidebar), matching: find.text('Quran')),
    );
    await _settle(tester);
    expect(_nowPlaying, findsNothing);
  });

  testWidgets('choosing Settings while on Settings closes now playing', (
    tester,
  ) async {
    await _shell(tester, AppRoutes.settings);
    await tester.tap(
      find.descendant(
        of: find.byType(Sidebar),
        matching: find.text('Settings'),
      ),
    );
    await _settle(tester);
    expect(_nowPlaying, findsNothing);
  });

  testWidgets('a search result on the same tab closes now playing', (
    tester,
  ) async {
    await _shell(tester, AppRoutes.quran);
    await _openSearch(tester);
    await tester.enterText(find.byType(TextField), 'merciful');
    await _settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settle(tester);
    expect(find.byType(TextField), findsNothing);
    expect(_nowPlaying, findsNothing);
    await tester.pump(const Duration(seconds: 4)); // highlight fades
  });

  testWidgets('the queue panel opens on top of now playing', (tester) async {
    await _shell(tester, AppRoutes.quran);
    await tester.tap(find.byTooltip('Queue'));
    await _settle(tester);
    expect(_nowPlaying, findsOneWidget);
    expect(find.byTooltip('Close queue').hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('Close queue'));
    await _settle(tester);
    expect(_queue, findsNothing);
    expect(_nowPlaying, findsOneWidget);
  });

  testWidgets('Esc closes search, then the queue, then now playing', (
    tester,
  ) async {
    await _shell(tester, AppRoutes.quran);
    await tester.tap(find.byTooltip('Queue'));
    await _settle(tester);
    await _openSearch(tester);
    expect(find.byType(TextField), findsOneWidget);

    await _esc(tester);
    expect(find.byType(TextField), findsNothing);
    expect(_queue, findsOneWidget);
    expect(_nowPlaying, findsOneWidget);

    await _esc(tester);
    expect(_queue, findsNothing);
    expect(_nowPlaying, findsOneWidget);

    await _esc(tester);
    expect(_nowPlaying, findsNothing);

    // Nothing left to close: Esc is not swallowed and nothing breaks.
    await _esc(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a narrow content area is overlaid by the queue, a wide one '
      'is pushed aside', (tester) async {
    Future<double> contentWidth(Size size) async {
      await _shell(tester, AppRoutes.library, size: size, nowPlaying: false);
      final content = find.byKey(const ValueKey('queue-host-content'));
      final before = tester.getSize(content).width;
      await tester.tap(find.byTooltip('Queue'));
      await _settle(tester);
      expect(find.byTooltip('Close queue').hitTestable(), findsOneWidget);
      final after = tester.getSize(content).width;
      final container = ProviderScope.containerOf(tester.element(content));
      container.read(queuePanelOpenProvider.notifier).state = false;
      await _settle(tester);
      return before - after;
    }

    expect(await contentWidth(const Size(880, 560)), 0);
    expect(await contentWidth(const Size(1024, 640)), 0);
    // The default window: 1280 - sidebar leaves 1059, so 739 beside the panel.
    expect(await contentWidth(defaultWindowSize), QueuePanel.width);
    expect(await contentWidth(const Size(1440, 900)), QueuePanel.width);
  });

  testWidgets('at the default window the queue leaves the reader header '
      'and now playing\'s close button in reach', (tester) async {
    await _shell(tester, AppRoutes.quran, size: defaultWindowSize);
    await tester.tap(find.byTooltip('Queue'));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Close (Esc)').hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('Close (Esc)'));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(_queue, findsOneWidget);
    final panelLeft = tester.getTopLeft(_queue).dx;
    final header = find.byType(AyahReaderHeader);
    expect(tester.getTopRight(header).dx, lessThanOrEqualTo(panelLeft));
    final buttons = find.descendant(
      of: header,
      matching: find.byType(IconButton),
    );
    expect(buttons, findsWidgets);
    for (final button in buttons.evaluate()) {
      expect(find.byWidget(button.widget).hitTestable(), findsOneWidget);
    }
  });

  testWidgets('where the queue lies over the content, a click beside it '
      'closes it and nothing underneath is pressed', (tester) async {
    await _shell(tester, AppRoutes.quran);
    await tester.tap(find.byTooltip('Queue'));
    await _settle(tester);
    expect(_queue, findsOneWidget);

    // Now playing's close button is under the panel's shade here.
    await tester.tapAt(
      tester.getCenter(find.byKey(const ValueKey('queue-host-content'))) -
          const Offset(QueuePanel.width / 2 + 40, 0),
    );
    await _settle(tester);
    expect(_queue, findsNothing);
    expect(_nowPlaying, findsOneWidget);
  });

  testWidgets('with a hadith open under the queue, one Esc closes only the '
      'queue and the next goes back to the list', (tester) async {
    await _shell(tester, AppRoutes.hadith, nowPlaying: false);
    for (final label in [
      fixtureCollection.title,
      'Virtues and Manners',
      fixtureHadith.title!,
    ]) {
      await tester.tap(find.text(label).first);
      await _settle(tester);
    }
    await tester.tap(find.byTooltip('Queue'));
    await _settle(tester);
    expect(find.byType(HadithDetailView), findsOneWidget);

    await _esc(tester);
    expect(_queue, findsNothing);
    expect(find.byType(HadithDetailView), findsOneWidget);

    await _esc(tester);
    expect(find.byType(HadithDetailView), findsNothing);
  });

  testWidgets('a queue pinned beside the content is not a layer: Esc goes '
      'to the screen and the queue stays', (tester) async {
    await _shell(
      tester,
      AppRoutes.hadith,
      size: const Size(1440, 900),
      nowPlaying: false,
    );
    for (final label in [
      fixtureCollection.title,
      'Virtues and Manners',
      fixtureHadith.title!,
    ]) {
      await tester.tap(find.text(label).first);
      await _settle(tester);
    }
    await tester.tap(find.byTooltip('Queue'));
    await _settle(tester);

    await _esc(tester);
    expect(find.byType(HadithDetailView), findsNothing);
    expect(_queue, findsOneWidget);

    await tester.tap(find.byTooltip('Open now playing'));
    await _settle(tester);
    await _esc(tester);
    expect(_nowPlaying, findsNothing);
    expect(_queue, findsOneWidget);
  });
}
