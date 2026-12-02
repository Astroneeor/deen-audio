import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/features/library/providers/library_providers.dart';
import 'package:deen_audio/features/library/providers/playback_history.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/library_repo_harness.dart';

class _Svc implements AudioPlayerService {
  void Function(Track, Duration?)? hook;

  @override
  set onTrackStarted(void Function(Track, Duration?)? f) => hook = f;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final h = LibraryRepoHarness();
  setUp(h.setUp);
  tearDown(h.tearDown);

  test('a started track is marked played and gets its duration', () async {
    await h.scan([libTrack('/m/a.mp3')]);
    final svc = _Svc();
    final c = ProviderContainer(
      overrides: [
        audioPlayerServiceProvider.overrideWithValue(svc),
        libraryRepositoryProvider.overrideWithValue(h.repo),
      ],
    );
    c.read(playbackHistoryProvider);
    expect(svc.hook, isNotNull);

    final a = await h.byPath('/m/a.mp3');
    svc.hook!(a, const Duration(seconds: 93));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final stored = await h.byPath('/m/a.mp3');
    expect(stored.lastPlayed, h.now);
    expect(stored.duration, 93000);

    c.dispose();
    expect(svc.hook, isNull);
  });

  test('a known duration is kept; unstored tracks are ignored', () async {
    await h.scan([libTrack('/m/a.mp3')]);
    final a = await h.byPath('/m/a.mp3');
    await h.repo.updateDuration(a, 5000);
    final known = await h.byPath('/m/a.mp3');
    await recordTrackStart(h.repo, known, const Duration(seconds: 9));
    expect((await h.byPath('/m/a.mp3')).duration, 5000);

    final loose = libTrack('/x/loose.mp3'); // no trackKey
    await recordTrackStart(h.repo, loose, const Duration(seconds: 9));
  });
}
