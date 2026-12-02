import 'package:deen_audio/core/theme/app_fonts.dart';
import 'package:deen_audio/features/hadith/ui/hadith_screen.dart';
import 'package:deen_audio/features/hadith/ui/hadith_search_section.dart';
import 'package:deen_audio/features/quran/providers/quran_search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_hadith.dart';

Future<FakeHadithBookmarks> _pump(
  WidgetTester tester, {
  bool empty = false,
}) async {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final bookmarks = FakeHadithBookmarks();
  await tester.pumpWidget(
    ProviderScope(
      overrides: hadithOverrides(empty: empty, b: bookmarks),
      child: const MaterialApp(home: Scaffold(body: HadithScreen())),
    ),
  );
  await tester.pumpAndSettle();
  return bookmarks;
}

void main() {
  testWidgets('without collections it points to Downloads', (tester) async {
    await _pump(tester, empty: true);
    expect(find.text('No hadith collections yet'), findsOneWidget);
    expect(find.text('Open Downloads'), findsOneWidget);
  });

  testWidgets('shows the HadeethEnc credit with its version', (tester) async {
    await _pump(tester);
    expect(find.text('HadeethEnc.com · v1.25.0'), findsOneWidget);
    expect(find.text('Check for updates'), findsOneWidget);
  });

  testWidgets('browse a collection, a category, then read a hadith', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text(fixtureCollection.title));
    await tester.pumpAndSettle();
    expect(find.text('The Creed'), findsOneWidget);
    expect(find.text('Choose a category on the left.'), findsOneWidget);

    await tester.tap(find.text('Virtues and Manners'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(fixtureHadith.title!).first);
    await tester.pumpAndSettle();

    final arabic = find.text(fixtureHadith.textArabic!);
    expect(arabic, findsOneWidget);
    final style = tester
        .widget<SelectableText>(
          find.widgetWithText(SelectableText, fixtureHadith.textArabic!),
        )
        .style!;
    expect(style.fontFamily, AppFonts.quranText);
    expect(Directionality.of(tester.element(arabic)), TextDirection.rtl);
    expect(find.text('[Authentic]'), findsOneWidget);
    expect(find.text('[Agreed upon]'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sincerity is a condition of every deed.'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('BENEFITS'), findsOneWidget);

    // Esc goes back to the list.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text(fixtureHadith.textArabic!), findsNothing);
  });

  testWidgets('bookmarking shows the hadith under Saved', (tester) async {
    final bookmarks = await _pump(tester);
    await tester.tap(find.text(fixtureCollection.title));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Virtues and Manners'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(fixtureHadith.title!).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bookmark hadith'));
    await tester.pumpAndSettle();
    expect(bookmarks.keys.value, [fixtureHadith.key]);
    expect(find.byTooltip('Remove bookmark'), findsOneWidget);

    await tester.tap(find.text('Saved · 1'));
    await tester.pumpAndSettle();
    expect(find.text(fixtureHadith.title!), findsOneWidget);
  });

  testWidgets('search lists matches across collections', (tester) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField), 'intent');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text(fixtureHadith.title!), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzqq');
    // The search starts on the next frame, then waits out its debounce.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('No hadith match this search.'), findsOneWidget);
  });

  testWidgets('the global search panel lists hadith in a section', (
    tester,
  ) async {
    String? opened;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...hadithOverrides(),
          quranSearchTextProvider.overrideWith((ref) => 'intentions'),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: HadithSearchSection(onOpen: (h) => opened = h.key),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('HADITH'), findsOneWidget);
    await tester.tap(find.text(fixtureHadith.title!));
    expect(opened, fixtureHadith.key);
  });
}
