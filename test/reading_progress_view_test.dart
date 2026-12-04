import 'package:deen_audio/core/models/ayah.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/features/quran/data/quran_repository.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/quran/ui/ayah_reader.dart';
import 'package:deen_audio/features/quran/ui/quran_screen.dart';
import 'package:deen_audio/features/reading/data/reading_session_tracker.dart';
import 'package:deen_audio/features/reading/data/reading_stats.dart';
import 'package:deen_audio/features/reading/providers/reading_providers.dart';
import 'package:deen_audio/features/reading/ui/reading_progress_view.dart';
import 'package:deen_audio/features/reading/ui/reading_tracker_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/empty_settings_repository.dart';
import 'support/reading_fixture.dart';

class _Repo implements QuranRepository {
  @override
  Future<void> saveLastRead(int surahNumber, int ayahNumber) async {}
  @override
  Future<({int surah, int ayah})?> getLastRead() async => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Surah _surah(int n, String en) => Surah()
  ..number = n
  ..name = 'سورة'
  ..englishName = en
  ..englishNameTranslation = en
  ..numberOfAyahs = 110
  ..revelationType = 'Meccan';

Future<ProviderContainer> _pump(
  WidgetTester tester,
  AsyncValue<ReadingStats> stats,
) async {
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      readingTrackerProvider.overrideWithValue(
        ReadingSessionTracker(
          sink: NoReadingSink(),
          now: () => DateTime.utc(2026, 3, 10, 12),
          newId: () => 'id',
          startTicker: false,
        ),
      ),
      readingStatsProvider.overrideWithValue(stats),
      quranRepositoryProvider.overrideWithValue(_Repo()),
      settingsRepositoryProvider.overrideWithValue(EmptySettingsRepository()),
      surahsProvider.overrideWith(
        (ref) => [_surah(1, 'Al-Faatiha'), _surah(18, 'Al-Kahf')],
      ),
      currentAyahsProvider.overrideWith(
        (ref) => [
          for (var i = 1; i <= 40; i++)
            Ayah()
              ..surahNumber = ref.watch(selectedSurahNumberProvider)
              ..ayahNumber = i
              ..arabicText = 'بسم الله'
              ..translation = 'Translation $i',
        ],
      ),
      bookmarkedAyahsProvider.overrideWith((ref) => <int>{}),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: QuranScreen())),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('the reader is tracked; "Your reading" swaps in the progress', (
    tester,
  ) async {
    await _pump(tester, AsyncData(readingStatsFixture()));
    expect(
      find.ancestor(
        of: find.byType(AyahReader),
        matching: find.byType(ReadingTrackerScope),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Your reading'));
    await tester.pumpAndSettle();
    expect(find.byType(ReadingProgressView), findsOneWidget);
    expect(find.byType(AyahReader), findsNothing);
    expect(find.text('Al-Kahf · ayah 45 of 110'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('1,204 of 6,236 ayahs'), findsOneWidget);
    expect(find.text('One khatm completed'), findsOneWidget);
  });

  testWidgets('the reader keeps its scroll position across the panes', (
    tester,
  ) async {
    final c = await _pump(tester, AsyncData(readingStatsFixture()));
    c.read(selectedSurahNumberProvider.notifier).state = 18;
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Translation 1'), findsNothing);

    await tester.tap(find.text('Your reading'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to reader'));
    await tester.pumpAndSettle();
    expect(find.text('Translation 1'), findsNothing);
    expect(find.byType(AyahReader), findsOneWidget);
  });

  testWidgets('Continue opens the surah in the reader', (tester) async {
    final c = await _pump(tester, AsyncData(readingStatsFixture()));
    await tester.tap(find.text('Your reading'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(c.read(selectedSurahNumberProvider), 18);
    expect(find.byType(AyahReader), findsOneWidget);
  });

  testWidgets('choosing a surah in the list returns to the reader', (
    tester,
  ) async {
    await _pump(tester, AsyncData(readingStatsFixture()));
    await tester.tap(find.text('Your reading'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Al-Faatiha · 110 ayahs'));
    await tester.pumpAndSettle();
    expect(find.byType(AyahReader), findsOneWidget);
  });

  testWidgets('before any reading: a gentle start, no streak shown', (
    tester,
  ) async {
    final c = await _pump(tester, AsyncData(emptyReadingStats()));
    await tester.tap(find.text('Your reading'));
    await tester.pumpAndSettle();
    expect(find.text('—'), findsOneWidget);
    await tester.tap(find.text('Start with Al-Fatiha'));
    await tester.pumpAndSettle();
    expect(c.read(selectedSurahNumberProvider), 1);
    expect(find.byType(AyahReader), findsOneWidget);
  });

  testWidgets('while loading, shimmer instead of a spinner', (tester) async {
    await _pump(tester, const AsyncLoading());
    await tester.tap(find.text('Your reading'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Continue'), findsNothing);
  });
}
