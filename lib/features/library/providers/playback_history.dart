import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/models/track.dart';
import '../data/library_repository.dart';
import 'library_providers.dart';

/// Records what the player starts: marks the track played (recently played,
/// Home "Continue") and stores its measured duration if the library had
/// none (scanned files). Tracks that were never stored are skipped.
@visibleForTesting
Future<void> recordTrackStart(
  LibraryRepository repo,
  Track track,
  Duration? duration,
) async {
  if (track.trackKey.isEmpty) return;
  try {
    await repo.markPlayed(track);
    final ms = duration?.inMilliseconds ?? 0;
    if (track.duration == 0 && ms > 0) {
      await repo.updateDuration(track, ms);
      track.duration = ms;
    }
  } catch (e) {
    debugPrint('Could not record play of ${track.title}: $e');
  }
}

/// Hooks [recordTrackStart] into the audio service. Watch it once at app
/// start (see `DeenAudioApp`); disposing it unhooks.
final playbackHistoryProvider = Provider<void>((ref) {
  final svc = ref.watch(audioPlayerServiceProvider);
  final repo = ref.watch(libraryRepositoryProvider);
  svc.onTrackStarted = (track, d) => recordTrackStart(repo, track, d);
  ref.onDispose(() => svc.onTrackStarted = null);
});
