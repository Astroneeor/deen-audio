// The compact top app bar: a title that is never cut short (down to 320 px,
// with a back button and actions beside it), 44 px buttons, and a screen
// asking the shell for its own title, back button and actions.
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/core/theme/app_theme.dart';
import 'package:deen_audio/shared/widgets/compact/compact_bar_override.dart';
import 'package:deen_audio/shared/widgets/compact/compact_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_render_harness.dart';
import 'support/phone_harness.dart';

const _long = 'Aal-i-Imraan · The Family of Imraan';

Finder _title(String text) =>
    find.descendant(of: find.byType(CompactTopBar), matching: find.text(text));

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpBar(
    WidgetTester tester, {
    required double width,
    double textScale = 1,
    Widget? titleWidget,
  }) async {
    tester.view.physicalSize = Size(width, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.night,
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: CompactTopBar(
                title: _long,
                titleWidget: titleWidget,
                onBack: () {},
                actions: [
                  CompactIconButton(
                    tooltip: 'Bookmarks',
                    icon: Icons.bookmark_outline,
                    onPressed: () {},
                  ),
                  CompactIconButton(
                    tooltip: 'Search',
                    icon: Icons.search,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final width in [320.0, 360.0, 390.0, 430.0]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('a long title is shown whole at ${width.round()} px, text '
          'scale $scale: it wraps and the bar grows', (tester) async {
        await pumpBar(tester, width: width, textScale: scale);
        expect(tester.takeException(), isNull);
        final title = tester.renderObject<RenderParagraph>(find.text(_long));
        expect(title.didExceedMaxLines, isFalse);
        // Every character is laid out inside the bar.
        final bar = tester.getRect(find.byType(CompactTopBar));
        expect(bar.height, greaterThanOrEqualTo(CompactTopBar.minHeight));
        final last = title.getBoxesForSelection(
          TextSelection(
            baseOffset: _long.length - 1,
            extentOffset: _long.length,
          ),
        );
        expect(last, isNotEmpty);
        final end = title.localToGlobal(last.last.toRect().bottomRight);
        expect(bar.contains(end - const Offset(1, 1)), isTrue);
        // Clear of the buttons either side.
        final text = tester.getRect(find.text(_long));
        expect(
          text.left,
          greaterThanOrEqualTo(tester.getRect(find.byTooltip('Back')).right),
        );
        expect(
          text.right,
          lessThanOrEqualTo(tester.getRect(find.byTooltip('Bookmarks')).left),
        );
      });
    }
  }

  testWidgets('a short title keeps the bar at its least height; buttons are '
      '44 px or more', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var backs = 0;
    await tester.pumpWidget(
      MaterialApp(
        // Desktop platforms pack buttons tighter; not these.
        theme: AppTheme.night.copyWith(visualDensity: VisualDensity.compact),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: CompactTopBar(title: 'Quran', onBack: () => backs++),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(CompactTopBar)).height,
      CompactTopBar.minHeight,
    );
    final back = tester.getSize(find.byType(CompactIconButton));
    expect(back.shortestSide, greaterThanOrEqualTo(44));
    await tester.tap(find.byTooltip('Back'));
    expect(backs, 1);
  });

  testWidgets('an Arabic title keeps its own direction and face', (
    tester,
  ) async {
    const name = 'ٱلْفَاتِحَة';
    await pumpBar(
      tester,
      width: 320,
      titleWidget: const Text(
        name,
        textDirection: TextDirection.rtl,
        style: TextStyle(fontFamily: 'Amiri Quran', fontSize: 24),
      ),
    );
    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.text(name));
    expect(text.data, name); // never altered
    expect(text.textDirection, TextDirection.rtl);
    // Read out by its plain title.
    expect(find.bySemanticsLabel(RegExp('Aal-i-Imraan')), findsOneWidget);
  });

  testWidgets('a screen can ask the shell for its own title, back button '
      'and actions; the default returns when it leaves', (tester) async {
    var backs = 0;
    final open = ValueNotifier(true);
    addTearDown(open.dispose);
    Widget quran() => ValueListenableBuilder(
      valueListenable: open,
      builder: (context, isOpen, _) => !isOpen
          ? const LightScreen(AppRoutes.quran)
          : CompactTopBarOverride(
              route: AppRoutes.quran,
              spec: CompactBarSpec(
                title: 'Al-Faatiha',
                onBack: () => backs++,
                actions: [
                  CompactIconButton(
                    tooltip: 'Bookmarks',
                    icon: Icons.bookmark_outline,
                    onPressed: () {},
                  ),
                ],
              ),
              child: const Text('reader'),
            ),
    );
    await pumpPhone(
      tester,
      AppRoutes.quran,
      theme: 'night',
      size: const Size(320, 568),
      tabs: {...lightTabs, AppRoutes.quran: quran},
    );
    expect(_title('Al-Faatiha'), findsOneWidget);
    expect(_title('Quran'), findsNothing);
    expect(find.byTooltip('Bookmarks'), findsOneWidget);
    expect(find.byTooltip('Search'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    expect(backs, 1);

    // Another tab has its own bar; coming back, the override still holds.
    await tester.tap(find.text('HOME'));
    await settle(tester);
    expect(_title('Home'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    await tester.tap(find.text('QURAN'));
    await settle(tester);
    expect(_title('Al-Faatiha'), findsOneWidget);

    open.value = false;
    await settle(tester);
    expect(_title('Quran'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    expect(find.byTooltip('Bookmarks'), findsNothing);
  });
}
