import 'package:deen_audio/core/theme/app_fonts.dart';
import 'package:deen_audio/features/adhkar/data/adhkar_repository.dart';
import 'package:deen_audio/features/adhkar/providers/adhkar_providers.dart';
import 'package:deen_audio/features/adhkar/ui/adhkar_screen.dart';
import 'package:deen_audio/shared/widgets/playback_shortcut_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _tasbih = Dhikr(id: 1, arabic: 'سُبْحَانَ اللهِ وَبِحَمْدِهِ', count: 3);
const _sleep = Dhikr(
  id: 2,
  arabic: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
  count: 1,
);

final _book = HisnBook([
  for (final id in HisnBook.featuredIds)
    AdhkarChapter(
      id: id,
      title: id == 27 ? 'أذكار الصباح والمساء' : 'باب $id',
      items: [id == 28 ? _sleep : _tasbih],
    ),
]);

Future<List<PlaybackShortcut>> _pump(
  WidgetTester tester, {
  Size size = const Size(1100, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final fired = <PlaybackShortcut>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [hisnBookProvider.overrideWith((ref) => _book)],
      child: MaterialApp(
        home: Scaffold(
          body: PlaybackShortcutScope(
            onShortcut: fired.add,
            child: const AdhkarScreen(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return fired;
}

void main() {
  testWidgets('opens on morning and evening, Arabic rtl in the Quran font', (
    tester,
  ) async {
    await _pump(tester);
    final arabic = find.text(_tasbih.arabic);
    expect(tester.widget<Text>(arabic).style?.fontFamily, AppFonts.quranText);
    expect(Directionality.of(tester.element(arabic)), TextDirection.rtl);
    expect(find.text('0 / 3'), findsOneWidget);
    expect(find.text('وقف لله تعالى'), findsOneWidget);
    expect(find.textContaining('hisnmuslim.com'), findsOneWidget);
  });

  testWidgets('tapping counts up to the target, then reset', (tester) async {
    await _pump(tester);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text(_tasbih.arabic));
      await tester.pump();
    }
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    await tester.tap(find.text('Reset counts'));
    await tester.pump();
    expect(find.text('0 / 3'), findsOneWidget);
  });

  testWidgets('Space and Enter count on a focused card, not play/pause', (
    tester,
  ) async {
    final fired = await _pump(tester);
    await tester.tap(find.text(_tasbih.arabic)); // focuses it, counts 1
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text('3 / 3'), findsOneWidget);
    expect(fired, isEmpty);
  });

  testWidgets('choosing a chapter shows its adhkar', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('باب 28').first);
    await tester.pumpAndSettle();
    expect(find.text(_sleep.arabic), findsOneWidget);
  });

  testWidgets('Arabic-only is said in English, and English finds the '
      'morning and evening chapter', (tester) async {
    await _pump(tester);
    // The text is as published; no translation is bundled or invented.
    expect(
      find.textContaining('An English translation will be added'),
      findsOneWidget,
    );
    expect(find.text('Search chapters (Arabic titles)'), findsOneWidget);
    expect(find.text('Morning and evening'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'morning');
    await tester.pumpAndSettle();
    expect(find.text('أذكار الصباح والمساء'), findsWidgets);
    expect(find.text('باب 28'), findsNothing);
    // Typing English keeps the field left-to-right.
    expect(
      tester.widget<TextField>(find.byType(TextField)).textDirection,
      isNot(TextDirection.rtl),
    );
  });

  testWidgets('the chapter filter narrows the list', (tester) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField), 'الصباح');
    await tester.pumpAndSettle();
    expect(find.text('باب 28'), findsNothing);
    expect(find.text('أذكار الصباح والمساء'), findsWidgets);
  });

  testWidgets('fits a small window', (tester) async {
    await _pump(tester, size: const Size(480, 360));
    expect(tester.takeException(), isNull);
  });
}
