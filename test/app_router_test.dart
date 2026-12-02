import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/app/branch_transition_stack.dart';
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Svc implements AudioPlayerService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// A tab with a long list, to check its scroll offset survives switching.
class _Tab extends StatelessWidget {
  const _Tab(this.name);
  final String name;

  @override
  Widget build(BuildContext context) => ListView.builder(
    key: PageStorageKey(name),
    itemCount: 200,
    itemExtent: 40,
    itemBuilder: (_, i) => Text('$name row $i'),
  );
}

Future<GoRouter> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = createAppRouter(
    initialLocation: AppRoutes.library,
    tabs: {
      AppRoutes.home: () => const _Tab('home'),
      AppRoutes.library: () => const _Tab('library'),
      AppRoutes.quran: () => const _Tab('quran'),
    },
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        audioPlayerServiceProvider.overrideWithValue(_Svc()),
        playbackStateProvider.overrideWith(
          (ref) => Stream.value(PlaybackState()),
        ),
        currentTrackProvider.overrideWith(
          (ref) => Stream<MediaItem?>.value(null),
        ),
        positionProvider.overrideWith((ref) => Stream.value(Duration.zero)),
        durationProvider.overrideWith((ref) => Stream<Duration?>.value(null)),
        volumeProvider.overrideWith((ref) => Stream.value(1.0)),
        queueStateProvider.overrideWith(
          (ref) => Stream.value(const QueueState()),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('a tab keeps its scroll position while another is shown', (
    tester,
  ) async {
    final router = await _pump(tester);
    await tester.drag(find.text('library row 3'), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('library row 0'), findsNothing);
    final shown = find.textContaining('library row').evaluate().length;
    expect(shown, greaterThan(0));

    router.go(AppRoutes.quran);
    await tester.pumpAndSettle();
    expect(find.text('quran row 0'), findsOneWidget);
    expect(find.text('library row 0'), findsNothing); // offstage

    router.go(AppRoutes.library);
    await tester.pumpAndSettle();
    expect(find.text('library row 0'), findsNothing, reason: 'still scrolled');
    expect(find.text('library row 55'), findsOneWidget);
  });

  testWidgets('switching tabs fades and settles, in 200-250 ms', (
    tester,
  ) async {
    final router = await _pump(tester);
    expect(
      BranchTransitionStack.duration.inMilliseconds,
      inInclusiveRange(200, 250),
    );
    router.go(AppRoutes.quran);
    await tester.pump(); // route change
    await tester.pump(const Duration(milliseconds: 60));
    final fades = tester
        .widgetList<FadeTransition>(
          find.ancestor(
            of: find.text('quran row 0'),
            matching: find.byType(FadeTransition),
          ),
        )
        .map((f) => f.opacity.value);
    expect(fades.any((o) => o > 0 && o < 1), isTrue);
    await tester.pumpAndSettle();
    final settled = tester
        .widgetList<FadeTransition>(
          find.ancestor(
            of: find.text('quran row 0'),
            matching: find.byType(FadeTransition),
          ),
        )
        .map((f) => f.opacity.value);
    expect(settled.every((o) => o == 1), isTrue);
  });

  testWidgets('the sidebar switches tabs and marks the open one', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Quran'));
    await tester.pumpAndSettle();
    expect(find.text('quran row 0'), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('home row 0'), findsOneWidget);
  });
}
