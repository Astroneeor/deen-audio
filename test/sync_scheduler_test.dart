import 'dart:async';

import 'package:deen_audio/core/sync/sync_remote.dart';
import 'package:deen_audio/core/sync/sync_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

// testWidgets runs in fake time, so timers advance with tester.pump.
void main() {
  late SyncScheduler scheduler;

  /// Stops the scheduler inside the test body: testWidgets checks for
  /// pending timers before tearDown runs.
  void testScheduler(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        try {
          await body(tester);
        } finally {
          scheduler.stop();
        }
      });

  late int syncs, pushes;
  late List<Object> failures;
  late StreamController<void> changes;
  Object? failNext;
  var now = DateTime.utc(2026, 12, 1, 12);

  SyncScheduler make() => SyncScheduler(
        sync: () async {
          syncs++;
          final f = failNext;
          if (f != null) throw f;
        },
        push: () async => pushes++,
        localChanges: changes.stream,
        onError: failures.add,
        interval: const Duration(minutes: 10),
        debounce: const Duration(seconds: 5),
        now: () => now, // DateTime.now does not follow fake time
      );

  setUp(() {
    syncs = 0;
    pushes = 0;
    failures = [];
    failNext = null;
    changes = StreamController<void>.broadcast();
    scheduler = make();
  });

  testScheduler('syncs on start and then every interval', (tester) async {
    scheduler.start();
    await tester.pump();
    expect(syncs, 1);
    await tester.pump(const Duration(minutes: 10));
    expect(syncs, 2);
    await tester.pump(const Duration(minutes: 10));
    expect(syncs, 3);
    scheduler.stop();
    await tester.pump(const Duration(minutes: 30));
    expect(syncs, 3);
  });

  testScheduler('local writes push once, after a quiet debounce',
      (tester) async {
    scheduler.start();
    await tester.pump();
    changes.add(null);
    await tester.pump(const Duration(seconds: 3));
    changes.add(null);
    await tester.pump(const Duration(seconds: 3));
    expect(pushes, 0);
    await tester.pump(const Duration(seconds: 3));
    expect(pushes, 1);
  });

  testScheduler('offline: retries with growing backoff, then back to normal',
      (tester) async {
    failNext = const SyncNetworkException('offline');
    scheduler.start();
    await tester.pump();
    expect(syncs, 1);
    expect(failures.single, isA<SyncNetworkException>());
    await tester.pump(const Duration(seconds: 30));
    expect(syncs, 2, reason: 'first retry after 30 s');
    await tester.pump(const Duration(seconds: 30));
    expect(syncs, 2, reason: 'second retry waits 60 s');
    await tester.pump(const Duration(seconds: 30));
    expect(syncs, 3);
    failNext = null;
    await tester.pump(const Duration(minutes: 2));
    expect(syncs, 4);
    await tester.pump(const Duration(minutes: 9));
    expect(syncs, 4, reason: 'success resets to the normal interval');
    await tester.pump(const Duration(minutes: 1));
    expect(syncs, 5);
  });

  testScheduler('resume syncs unless a sync just ran', (tester) async {
    scheduler.start();
    await tester.pump();
    scheduler.onResume();
    await tester.pump();
    expect(syncs, 1, reason: 'synced moments ago');
    await tester.pump(const Duration(minutes: 3));
    now = now.add(const Duration(minutes: 3));
    scheduler.onResume();
    await tester.pump();
    expect(syncs, 2);
  });

  testScheduler('a session the server refused stops retries', (tester) async {
    failNext = const SyncAuthException('expired');
    scheduler.start();
    await tester.pump();
    await tester.pump(const Duration(minutes: 30));
    expect(syncs, 1);
    expect(failures.single, isA<SyncAuthException>());
  });

  testScheduler('changes the server refused are not sent again on its own; '
      'Sync now tries once more', (tester) async {
    failNext = const SyncForbiddenException('playlists');
    scheduler.start();
    await tester.pump();
    expect(failures.single, isA<SyncForbiddenException>());
    changes.add(null);
    await tester.pump(const Duration(hours: 1));
    now = now.add(const Duration(hours: 1));
    scheduler.onResume();
    await tester.pump();
    expect((syncs, pushes), (1, 0));

    await scheduler.syncNow();
    expect(syncs, 2);
    await tester.pump(const Duration(hours: 1));
    expect(syncs, 2, reason: 'refused again');

    failNext = null;
    await scheduler.syncNow();
    await tester.pump(const Duration(minutes: 10));
    expect(syncs, 4, reason: 'back to the usual interval');
  });
}
