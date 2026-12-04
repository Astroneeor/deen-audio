import 'package:deen_audio/app/branch_transition_stack.dart';
import 'package:deen_audio/core/models/ayah.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/features/quran/data/quran_repository.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/quran/ui/ayah_reader.dart';
import 'package:deen_audio/features/reading/data/reading_session_tracker.dart';
import 'package:deen_audio/features/reading/providers/reading_providers.dart';
import 'package:deen_audio/features/reading/ui/reading_tracker_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/empty_settings_repository.dart';

class _Tracker implements ReadingSessionTracker {
  final calls = <String>[];

  @override
  void show(int surah, int first, int last) {
    final c = 'show $surah:$first-$last';
    if (calls.isEmpty || calls.last != c) calls.add(c);
  }

  @override
  void hide() {
    if (calls.isEmpty || calls.last != 'hide') calls.add('hide');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Repo implements QuranRepository {
  @override
  Future<void> saveLastRead(int surahNumber, int ayahNumber) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Surah _surah(int n, int count) => Surah()
  ..number = n
  ..name = 'سورة'
  ..englishName = 'Surah $n'
  ..englishNameTranslation = 'T$n'
  ..numberOfAyahs = count
  ..revelationType = 'Meccan';

const _counts = {1: 60, 2: 3};

List<Ayah> _ayahs(int surah) => [
  for (var i = 1; i <= _counts[surah]!; i++)
    Ayah()
      ..surahNumber = surah
      ..ayahNumber = i
      ..arabicText = 'بسم الله'
      ..translation = 'Translation $i',
];

Future<(_Tracker, ProviderContainer)> _pump(
  WidgetTester tester, {
  ValueNotifier<bool>? active,
  ValueNotifier<int>? tab,
}) async {
  final tracker = _Tracker();
  final container = ProviderContainer(
    overrides: [
      readingTrackerProvider.overrideWithValue(tracker),
      quranRepositoryProvider.overrideWithValue(_Repo()),
      settingsRepositoryProvider.overrideWithValue(EmptySettingsRepository()),
      surahsProvider.overrideWith((ref) => [_surah(1, 60), _surah(2, 3)]),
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
      child: MaterialApp(
        home: Scaffold(
          // Tabs are kept alive, as in the app's shell: tab 0 is the
          // reader, tab 1 another screen.
          body: ValueListenableBuilder<int>(
            valueListenable: tab ?? ValueNotifier(0),
            builder: (_, index, __) => BranchTransitionStack(
              index: index,
              children: [
                ValueListenableBuilder<bool>(
                  valueListenable: active ?? ValueNotifier(true),
                  builder: (_, on, __) => ReadingTrackerScope(
                    active: on,
                    child: const AyahReader(),
                  ),
                ),
                const Text('another tab'),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (tracker, container);
}

void main() {
  testWidgets('reports the opening screen without any scrolling', (
    tester,
  ) async {
    final (tracker, _) = await _pump(tester);
    expect(tracker.calls.first, startsWith('show 1:1-'));
  });

  testWidgets('scrolling moves the reported range down the surah', (
    tester,
  ) async {
    final (tracker, _) = await _pump(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    final last = tracker.calls.last;
    expect(last, startsWith('show 1:'));
    final first = int.parse(last.split(':')[1].split('-').first);
    expect(first, greaterThan(1));
  });

  testWidgets('a short surah that fits is reported whole', (tester) async {
    final (tracker, container) = await _pump(tester);
    container.read(selectedSurahNumberProvider.notifier).state = 2;
    await tester.pumpAndSettle();
    expect(tracker.calls, contains('hide'));
    expect(tracker.calls.last, 'show 2:1-3');
  });

  testWidgets('the app leaving the front hides the reader, return resumes', (
    tester,
  ) async {
    final (tracker, _) = await _pump(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(tracker.calls.last, 'hide');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(tracker.calls.last, startsWith('show 1:1-'));
  });

  testWidgets('removing the reader hides it', (tester) async {
    final (tracker, _) = await _pump(tester);
    await tester.pumpWidget(const SizedBox());
    expect(tracker.calls.last, 'hide');
  });

  testWidgets('an inactive (covered) reader is hidden, then shown again', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    final (tracker, _) = await _pump(tester, active: active);
    active.value = false;
    await tester.pump();
    expect(tracker.calls.last, 'hide');
    active.value = true;
    await tester.pump();
    expect(tracker.calls.last, startsWith('show 1:1-'));
  });

  testWidgets('switching to another tab hides the reader, coming back shows '
      'it again', (tester) async {
    final tab = ValueNotifier(0);
    final (tracker, _) = await _pump(tester, tab: tab);
    expect(tracker.calls.last, startsWith('show 1:1-'));

    tab.value = 1;
    await tester.pump();
    expect(tracker.calls.last, 'hide');
    await tester.pumpAndSettle();
    expect(tracker.calls.last, 'hide');

    tab.value = 0;
    await tester.pumpAndSettle();
    expect(tracker.calls.last, startsWith('show 1:1-'));
  });

  testWidgets('a surah opened while on another tab (recitation moving on) '
      'is not credited until the reader is back', (tester) async {
    final tab = ValueNotifier(0);
    final (tracker, container) = await _pump(tester, tab: tab);
    tab.value = 1;
    await tester.pumpAndSettle();
    final before = tracker.calls.length;

    container.read(selectedSurahNumberProvider.notifier).state = 2;
    await tester.pumpAndSettle();
    expect(tracker.calls.skip(before), isNot(contains(startsWith('show'))));

    tab.value = 0;
    await tester.pumpAndSettle();
    expect(tracker.calls.last, 'show 2:1-3');
  });

  testWidgets('the app coming back to the front does not credit a reader '
      'on a hidden tab', (tester) async {
    final tab = ValueNotifier(0);
    final (tracker, _) = await _pump(tester, tab: tab);
    tab.value = 1;
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(tracker.calls.last, 'hide');
  });
}
