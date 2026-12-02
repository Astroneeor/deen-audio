// The reader's position: a new surah opens at its top, the last-read ayah
// (not only the surah) is restored, and the saved position is the first
// ayah really on screen (measured, not guessed from the scroll ratio).
import 'package:deen_audio/core/models/ayah.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/features/quran/data/quran_repository.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_search_providers.dart';
import 'package:deen_audio/features/quran/ui/ayah_reader.dart';
import 'package:deen_audio/features/quran/ui/ayah_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/empty_settings_repository.dart';

class _Repo implements QuranRepository {
  final saved = <String>[];

  @override
  Future<void> saveLastRead(int surahNumber, int ayahNumber) async =>
      saved.add('$surahNumber:$ayahNumber');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Surah _surah(int n) => Surah()
  ..number = n
  ..name = 'سورة'
  ..englishName = 'Surah $n'
  ..englishNameTranslation = 'T$n'
  ..numberOfAyahs = 80
  ..revelationType = 'Meccan';

/// Very uneven ayahs: the first half short, the second half long, so a
/// scroll-ratio guess is far off.
List<Ayah> _ayahs(int surah) => [
  for (var i = 1; i <= 80; i++)
    Ayah()
      ..surahNumber = surah
      ..ayahNumber = i
      ..arabicText = List.filled(i <= 40 ? 1 : 30, 'بسم الله').join(' ')
      ..translation = 'Translation $surah:$i',
];

Future<(ProviderContainer, _Repo)> _pump(WidgetTester tester) async {
  final repo = _Repo();
  final container = ProviderContainer(
    overrides: [
      quranRepositoryProvider.overrideWithValue(repo),
      settingsRepositoryProvider.overrideWithValue(EmptySettingsRepository()),
      surahsProvider.overrideWith((ref) => [_surah(1), _surah(2)]),
      currentAyahsProvider.overrideWith(
        (ref) => _ayahs(ref.watch(selectedSurahNumberProvider)),
      ),
      bookmarkedAyahsProvider.overrideWith((ref) => <int>{}),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: AyahReader())),
    ),
  );
  await tester.pumpAndSettle();
  return (container, repo);
}

/// The ayah whose tile is at the top of the list viewport.
int _topAyah(WidgetTester tester) {
  final top = tester.getRect(find.byType(ListView)).top;
  var best = -1;
  var bestDy = double.infinity;
  for (final e in find.byType(AyahTile).evaluate()) {
    final tile = e.widget as AyahTile;
    final r = tester.getRect(find.byWidget(tile));
    if (r.bottom > top + 24 && r.top < bestDy) {
      bestDy = r.top;
      best = tile.ayah.ayahNumber;
    }
  }
  return best;
}

void main() {
  testWidgets('a new surah opens at its top, not at the old offset', (
    tester,
  ) async {
    final (c, _) = await _pump(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -4000));
    await tester.pumpAndSettle();
    expect(_topAyah(tester), greaterThan(5));

    c.read(selectedSurahNumberProvider.notifier).state = 2;
    await tester.pumpAndSettle();
    expect(find.text('Translation 2:1'), findsOneWidget);
    expect(_topAyah(tester), 1);
  });

  testWidgets('the visible range and saved position are measured', (
    tester,
  ) async {
    final (c, repo) = await _pump(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -6000));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600)); // save interval
    final top = _topAyah(tester);
    final visible = c.read(visibleAyahsProvider)!;
    expect(visible.surah, 1);
    expect(visible.first, top);
    expect(visible.last, greaterThanOrEqualTo(top));
    expect(repo.saved.last, '1:$top');
  });

  testWidgets('opening the reader does not overwrite the last-read ayah', (
    tester,
  ) async {
    final (_, repo) = await _pump(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(repo.saved, isEmpty);
  });

  testWidgets('a quiet reveal puts the ayah at the top, unhighlighted', (
    tester,
  ) async {
    final (c, _) = await _pump(tester);
    c.read(quranSearchActionsProvider).revealAyah(2, 57);
    await tester.pumpAndSettle();
    expect(c.read(selectedSurahNumberProvider), 2);
    expect(_topAyah(tester), 57);
    final req = c.read(ayahFocusRequestProvider)!;
    expect(req.highlight, isFalse);
  });
}
