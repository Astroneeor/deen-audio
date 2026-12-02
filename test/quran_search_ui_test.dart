import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_search_providers.dart';
import 'package:deen_audio/features/quran/ui/search/open_quran_search.dart';
import 'package:deen_audio/features/quran/ui/search/quran_search_panel.dart';
import 'package:deen_audio/features/quran/ui/search/search_result_tile.dart';
import 'package:deen_audio/features/quran/ui/search/search_states.dart';
import 'package:deen_audio/shared/widgets/playback_shortcut_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/fake_quran_search.dart';

class _App {
  final fired = <PlaybackShortcut>[];
  final repo = FakeQuranSearchRepository();
  late final ProviderContainer container;
  late final GoRouter router;
}

/// The app shell in miniature: playback shortcuts and the search shortcuts
/// around a go_router shell with a Library page and the Quran reader route.
Future<_App> _pump(WidgetTester tester) async {
  final app = _App();
  app.router = GoRouter(
    initialLocation: AppRoutes.library,
    routes: [
      ShellRoute(
        builder: (_, __, child) => QuranSearchShortcuts(
          child: PlaybackShortcutScope(
            onShortcut: app.fired.add,
            child: Scaffold(body: child),
          ),
        ),
        routes: [
          GoRoute(
              path: AppRoutes.library,
              builder: (_, __) => const Text('library page')),
          GoRoute(
              path: AppRoutes.quran,
              builder: (_, __) => const Text('reader page')),
        ],
      ),
    ],
  );
  app.container = ProviderContainer(overrides: [
    quranSearchRepositoryProvider.overrideWithValue(app.repo),
    quranInitProvider.overrideWith((ref) async {}),
  ]);
  addTearDown(app.container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: app.container,
    child: MaterialApp.router(routerConfig: app.router),
  ));
  return app;
}

Future<void> _chord(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

/// Lets the debounce elapse and the search finish.
Future<void> _settleSearch(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(quranSearchDebounce + const Duration(milliseconds: 10));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await _settleSearch(tester);
}

void main() {
  testWidgets('Ctrl+K and Ctrl+F open the search; Esc closes it',
      (tester) async {
    await _pump(tester);
    expect(find.byType(QuranSearchPanel), findsNothing);

    await _chord(tester, LogicalKeyboardKey.keyK);
    expect(find.byType(QuranSearchPanel), findsOneWidget);
    expect(find.byType(SearchHint), findsOneWidget); // calm empty state

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(QuranSearchPanel), findsNothing);

    await _chord(tester, LogicalKeyboardKey.keyF);
    expect(find.byType(QuranSearchPanel), findsOneWidget);
  });

  testWidgets('results appear as you type, debounced, with matches marked',
      (tester) async {
    final app = await _pump(tester);
    await _chord(tester, LogicalKeyboardKey.keyK);

    await tester.enterText(find.byType(TextField), 'me');
    await tester.enterText(find.byType(TextField), 'merc');
    await tester.enterText(find.byType(TextField), 'mercy');
    await _settleSearch(tester);
    // Only the last text was searched.
    expect(app.repo.queries, ['translation : "mercy"*']);

    expect(find.byType(SearchResultTile), findsNWidgets(2));
    expect(find.text("Al-A'raaf"), findsOneWidget);
    expect(find.text('7:156'), findsOneWidget);
    expect(find.text('2 ayahs'), findsOneWidget);
    final marked = <String?>[];
    for (final r in tester.widgetList<RichText>(find.descendant(
        of: find.byType(SearchResultTile), matching: find.byType(RichText)))) {
      r.text.visitChildren((span) {
        if (span is TextSpan && span.style?.fontWeight == FontWeight.w700) {
          marked.add(span.text);
        }
        return true;
      });
    }
    expect(marked, contains('mercy'));
  });

  testWidgets('no results shows a calm message', (tester) async {
    await _pump(tester);
    await _chord(tester, LogicalKeyboardKey.keyK);
    await _type(tester, 'zzqq');
    expect(find.byType(SearchNoResults), findsOneWidget);
    expect(find.textContaining('No ayah matches'), findsOneWidget);
  });

  testWidgets('playback keys do not fire while typing in the search',
      (tester) async {
    final app = await _pump(tester);
    await _chord(tester, LogicalKeyboardKey.keyK);
    for (final key in [
      LogicalKeyboardKey.space,
      LogicalKeyboardKey.keyN,
      LogicalKeyboardKey.keyS,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
    ]) {
      await tester.sendKeyEvent(key);
    }
    await tester.pumpAndSettle();
    expect(app.fired, isEmpty);
  });

  testWidgets('↓/↑ move the selection and Enter opens it in the reader',
      (tester) async {
    final app = await _pump(tester);
    await _chord(tester, LogicalKeyboardKey.keyK);
    await _type(tester, 'merciful');
    await _type(tester, 'mercy');

    bool selected(int i) => tester
        .widget<SearchResultTile>(find.byType(SearchResultTile).at(i))
        .selected;
    expect(selected(0), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown); // stops at end
    await tester.pumpAndSettle();
    expect(selected(1), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(selected(1), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(QuranSearchPanel), findsNothing);
    expect(find.text('reader page'), findsOneWidget);
    expect(app.container.read(selectedSurahNumberProvider), 21);
    final req = app.container.read(ayahFocusRequestProvider)!;
    expect(req.isFor(21, 107), isTrue);
  });

  testWidgets('reopening keeps the last search; clicking a result opens it',
      (tester) async {
    final app = await _pump(tester);
    await _chord(tester, LogicalKeyboardKey.keyK);
    await _type(tester, 'merciful');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    await _chord(tester, LogicalKeyboardKey.keyK);
    await tester.pumpAndSettle();
    expect(find.byType(SearchResultTile), findsOneWidget);
    await tester.tap(find.byType(SearchResultTile));
    await tester.pumpAndSettle();
    expect(app.container.read(ayahFocusRequestProvider)!.isFor(1, 3), isTrue);
    expect(find.text('reader page'), findsOneWidget);
  });

  testWidgets('choosing an example word searches for it', (tester) async {
    final app = await _pump(tester);
    await _chord(tester, LogicalKeyboardKey.keyK);
    await tester.tap(find.text('mercy'));
    await _settleSearch(tester);
    expect(app.repo.queries.last, 'translation : "mercy"*');
    expect(find.byType(SearchResultTile), findsNWidgets(2));
  });
}
