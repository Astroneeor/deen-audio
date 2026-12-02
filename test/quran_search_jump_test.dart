// Opening a search result scrolls the reader to the ayah and highlights it.
import 'package:deen_audio/core/models/ayah.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/features/quran/data/quran_repository.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_search_providers.dart';
import 'package:deen_audio/features/quran/ui/ayah_jump.dart';
import 'package:deen_audio/features/quran/ui/ayah_reader.dart';
import 'package:deen_audio/features/quran/ui/ayah_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/empty_settings_repository.dart';

class _Repo implements QuranRepository {
  @override
  Future<void> saveLastRead(int surahNumber, int ayahNumber) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Surah _surah(int n) => Surah()
  ..number = n
  ..name = 'سورة'
  ..englishName = 'Surah $n'
  ..englishNameTranslation = 'T$n'
  ..numberOfAyahs = 60
  ..revelationType = 'Meccan';

/// Ayahs of uneven length, as in the Quran.
List<Ayah> _ayahs(int surah) => [
      for (var i = 1; i <= 60; i++)
        Ayah()
          ..surahNumber = surah
          ..ayahNumber = i
          ..arabicText = List.filled(1 + (i * 7) % 23, 'بسم الله').join(' ')
          ..translation = 'Translation $surah:$i',
    ];

Future<ProviderContainer> _pump(WidgetTester tester) async {
  final container = ProviderContainer(overrides: [
    quranRepositoryProvider.overrideWithValue(_Repo()),
    settingsRepositoryProvider.overrideWithValue(EmptySettingsRepository()),
    surahsProvider.overrideWith((ref) => [_surah(1), _surah(2)]),
    currentAyahsProvider
        .overrideWith((ref) => _ayahs(ref.watch(selectedSurahNumberProvider))),
    bookmarkedAyahsProvider.overrideWith((ref) => <int>{}),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const MaterialApp(home: Scaffold(body: AyahReader())),
  ));
  await tester.pumpAndSettle();
  return container;
}

Finder _tile(int ayah) => find.byWidgetPredicate(
    (w) => w is AyahTile && w.ayah.ayahNumber == ayah,
    description: 'AyahTile $ayah');

double _opacity(WidgetTester tester, int ayah) => tester
    .widget<AnimatedOpacity>(find.descendant(
        of: find.byWidgetPredicate(
            (w) => w is AyahJumpTarget && w.ayah.ayahNumber == ayah),
        // The jump highlight layer (the tile has its own reciting mark).
        matching: find.descendant(
            of: find.byType(IgnorePointer),
            matching: find.byType(AnimatedOpacity))).first)
    .opacity;

void _expectInView(WidgetTester tester, int ayah) {
  expect(_tile(ayah), findsOneWidget);
  final list = tester.getRect(find.byType(ListView));
  final tile = tester.getRect(_tile(ayah));
  expect(tile.top, greaterThanOrEqualTo(list.top - 1), reason: 'ayah $ayah');
  expect(tile.top, lessThan(list.bottom - 40), reason: 'ayah $ayah');
}

void main() {
  testWidgets('opening an ayah in another surah scrolls to it, lit',
      (tester) async {
    final container = await _pump(tester);
    expect(_tile(52), findsNothing);

    container.read(quranSearchActionsProvider).openAyah(2, 52);
    await tester.pumpAndSettle();

    expect(container.read(selectedSurahNumberProvider), 2);
    expect(find.text('Translation 2:52'), findsOneWidget);
    _expectInView(tester, 52);
    expect(_opacity(tester, 52), 1);

    // The highlight fades after a few seconds.
    await tester.pump(AyahJumpTarget.hold);
    await tester.pumpAndSettle();
    expect(_opacity(tester, 52), 0);
  });

  testWidgets('opening an earlier ayah in the same surah scrolls back',
      (tester) async {
    final container = await _pump(tester);
    container.read(quranSearchActionsProvider).openAyah(1, 58);
    await tester.pumpAndSettle();
    _expectInView(tester, 58);

    container.read(quranSearchActionsProvider).openAyah(1, 4);
    await tester.pumpAndSettle();
    _expectInView(tester, 4);
    expect(_opacity(tester, 4), 1);
    await tester.pump(AyahJumpTarget.hold);
    await tester.pumpAndSettle();
  });

  testWidgets('opening the same ayah again lights it again', (tester) async {
    final container = await _pump(tester);
    final actions = container.read(quranSearchActionsProvider);
    actions.openAyah(1, 30);
    await tester.pumpAndSettle();
    await tester.pump(AyahJumpTarget.hold);
    await tester.pumpAndSettle();
    expect(_opacity(tester, 30), 0);

    actions.openAyah(1, 30);
    await tester.pumpAndSettle();
    expect(_opacity(tester, 30), 1);
    await tester.pump(AyahJumpTarget.hold);
    await tester.pumpAndSettle();
  });
}
