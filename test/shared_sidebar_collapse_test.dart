import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/desktop/desktop_providers.dart';
import 'package:deen_audio/core/desktop/desktop_startup.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/shared/widgets/sidebar.dart';
import 'package:deen_audio/shared/widgets/sidebar_mini_player.dart';
import 'package:deen_audio/shared/widgets/sidebar_parts.dart';
import 'package:deen_audio/shared/widgets/sidebar_shortcuts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/test_database.dart';

class _Svc implements AudioPlayerService {
  final calls = <String>[];
  @override
  Future<void> pause() async => calls.add('pause');
  @override
  Future<void> resume() async => calls.add('resume');
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

GoRouter _router() => GoRouter(
      initialLocation: AppRoutes.library,
      routes: [
        ShellRoute(
          builder: (_, __, child) => SidebarShortcuts(
            child: Scaffold(
              body: Row(children: [const Sidebar(), Expanded(child: child)]),
            ),
          ),
          routes: [
            for (final path in [
              AppRoutes.library,
              AppRoutes.quran,
              AppRoutes.adhkar,
              AppRoutes.prayer,
              AppRoutes.downloads,
              AppRoutes.settings,
            ])
              GoRoute(
                path: path,
                pageBuilder: (_, __) =>
                    NoTransitionPage(child: Text('page $path')),
              ),
          ],
        ),
      ],
    );

double _sidebarWidth(WidgetTester tester) =>
    tester.getSize(find.byType(Sidebar)).width;

void main() {
  late AppDatabase db;
  late _Svc svc;
  late StreamController<Duration> position;

  setUp(() {
    db = testDatabase();
    svc = _Svc();
    position = StreamController<Duration>.broadcast();
  });
  tearDown(() async {
    await position.close();
    await db.close();
  });

  Future<void> pump(WidgetTester tester,
      {bool collapsed = false, MediaItem? track, bool playing = false}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        desktopStartupProvider
            .overrideWithValue(DesktopStartup(sidebarCollapsed: collapsed)),
        audioPlayerServiceProvider.overrideWithValue(svc),
        currentTrackProvider.overrideWith((_) => Stream.value(track)),
        playbackStateProvider
            .overrideWith((_) => Stream.value(PlaybackState(playing: playing))),
        positionProvider.overrideWith((_) => position.stream),
        durationProvider.overrideWith(
            (_) => Stream.value(const Duration(minutes: 4))),
      ],
      child: MaterialApp.router(routerConfig: _router()),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('collapse button folds the sidebar to a rail and saves it',
      (tester) async {
    await pump(tester);
    expect(_sidebarWidth(tester), sidebarExpandedWidth);
    expect(find.text('Quran'), findsOneWidget);

    await tester.tap(find.byTooltip('Collapse sidebar (Ctrl+B)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Mid-animation: narrower, already in rail layout, nothing overflows.
    expect(_sidebarWidth(tester), lessThan(sidebarExpandedWidth));
    await tester.pumpAndSettle();

    expect(_sidebarWidth(tester), sidebarRailWidth);
    expect(find.text('Quran'), findsNothing);
    expect(find.byTooltip('Quran'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsOneWidget);
    expect(find.byTooltip('Search (Ctrl+K)'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final saved = await tester.runAsync(
        () => DeviceSettingsRepository(db).read(sidebarCollapsedKey));
    expect(saved, 'true');

    await tester.tap(find.byTooltip('Quran'));
    await tester.pumpAndSettle();
    expect(find.text('page /quran'), findsOneWidget);
  });

  testWidgets('Ctrl+B toggles the sidebar', (tester) async {
    await pump(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(_sidebarWidth(tester), sidebarRailWidth);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    // Every step of the expansion lays out cleanly.
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(_sidebarWidth(tester), sidebarExpandedWidth);
  });

  testWidgets('starts collapsed when saved so; no mini player when idle',
      (tester) async {
    await pump(tester, collapsed: true);
    expect(_sidebarWidth(tester), sidebarRailWidth);
    expect(find.byType(MiniProgressRing), findsNothing);
  });

  testWidgets('rail mini player plays / pauses and shows progress',
      (tester) async {
    await pump(tester,
        collapsed: true,
        track: const MediaItem(id: '1', title: 'Yaseen', artist: 'Alafasy'));

    expect(find.byTooltip('Yaseen\nAlafasy'), findsOneWidget);
    await tester.tap(find.byTooltip('Play'));
    expect(svc.calls, ['resume']);

    position.add(const Duration(minutes: 1));
    await tester.pump();
    final painter = tester
        .widget<CustomPaint>(find.descendant(
            of: find.byType(MiniProgressRing),
            matching: find.byType(CustomPaint)))
        .painter as MiniRingPainter;
    expect(painter.progress, closeTo(0.25, 0.001));
  });

  testWidgets('mini player is only in the rail', (tester) async {
    await pump(tester,
        track: const MediaItem(id: '1', title: 'Yaseen'), playing: true);
    expect(find.byType(SidebarMiniPlayer), findsNothing);
  });

  testWidgets('rail does not overflow in a short window', (tester) async {
    tester.view.physicalSize = const Size(700, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester,
        collapsed: true, track: const MediaItem(id: '1', title: 'Yaseen'));
    expect(tester.takeException(), isNull);
  });
}
