// Measures the two library costs named in the Spotify audit on 5,000 tracks:
// writing a scan (audit #7) and hearting a track until the live list shows
// it (audit #6). Numbers are printed; the checks are about correctness, with
// only a loose ceiling so a slow CI machine does not fail them.
import 'dart:async';

import 'package:deen_audio/core/models/track.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/library_repo_harness.dart';

const _n = 5000;

List<Track> _many() => [
  for (var i = 0; i < _n; i++) libTrack('/m/Nasheeds/a${i ~/ 100}/t$i.mp3'),
];

void main() {
  final h = LibraryRepoHarness();
  setUp(h.setUp);
  tearDown(h.tearDown);

  test('scan of $_n files is written quickly', () async {
    final sw = Stopwatch()..start();
    await h.scan(_many());
    final first = sw.elapsedMilliseconds;
    sw.reset();
    await h.scan(_many()); // rescan: every row already known
    final again = sw.elapsedMilliseconds;
    // ignore: avoid_print
    print('perf: scan write $_n new = ${first}ms, rescan = ${again}ms');
    expect(await h.repo.count(), _n);
    expect(first, lessThan(20000));
  });

  test('hearting a track reaches the live list quickly', () async {
    await h.scan(_many());
    final target = (await h.repo.getAllTracks())[_n ~/ 2];
    final seen = Completer<int>();
    final sw = Stopwatch();
    final sub = h.repo.watchAllTracks().listen((tracks) {
      if (!sw.isRunning) return;
      final t = tracks.firstWhere((t) => t.trackKey == target.trackKey);
      if (t.isFavorite && !seen.isCompleted) {
        seen.complete(sw.elapsedMilliseconds);
      }
    });
    await Future<void>.delayed(const Duration(milliseconds: 300));
    sw.start();
    await h.repo.toggleFavorite(target);
    final ms = await seen.future.timeout(const Duration(seconds: 20));
    await sub.cancel();
    // ignore: avoid_print
    print('perf: heart -> live list ($_n tracks) = ${ms}ms');
    expect(ms, lessThan(20000));
  });
}
