import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/platform_capabilities.dart';
import 'alert_player.dart';
import 'audio_handler.dart';
import 'audio_player_service.dart';
import 'playback_error.dart';
import 'queue_manager.dart';

// ── Riverpod providers ────────────────────────────────────────────────────────

/// The raw audio handler. Overridden in ProviderScope at startup (main.dart
/// builds it before runApp). Never access this directly from feature code.
final audioHandlerProvider = Provider<DeenAudioHandler>((ref) {
  throw UnimplementedError(
    'audioHandlerProvider must be overridden at startup',
  );
});

/// The app's audio API. Use this from all feature code and widgets.
final audioPlayerServiceProvider = Provider<AudioPlayerService>((ref) {
  return AudioPlayerService(
    ref.watch(audioHandlerProvider),
    ref.watch(alertPlayerProvider),
  );
});

/// Why there is no sound right now (a file or stream that would not open, a
/// missing audio engine, a start the platform refused), or null. The player
/// bar shows its [PlaybackError.message] as one line.
final playbackErrorProvider = StreamProvider<PlaybackError?>((ref) {
  return ref.watch(audioPlayerServiceProvider).playbackErrorStream;
});

/// Whether this platform lets the app set the volume. False in iOS
/// browsers, where the volume slider, mute and fades do nothing and are
/// best hidden.
final volumeControlSupportedProvider = Provider<bool>(
  (ref) => ref.watch(platformCapabilitiesProvider).honoursVolume,
);

/// Current OS-level playback state.
final playbackStateProvider = StreamProvider<PlaybackState>((ref) {
  return ref.watch(audioPlayerServiceProvider).playbackStateStream;
});

/// Metadata of the currently loaded track.
final currentTrackProvider = StreamProvider<MediaItem?>((ref) {
  return ref.watch(audioPlayerServiceProvider).currentTrackStream;
});

/// Position within the current track.
final positionProvider = StreamProvider<Duration>((ref) {
  return ref.watch(audioPlayerServiceProvider).positionStream;
});

/// Duration of the current track (null until loaded).
final durationProvider = StreamProvider<Duration?>((ref) {
  return ref.watch(audioPlayerServiceProvider).durationStream;
});

/// Volume level (0.0–1.0).
final volumeProvider = StreamProvider<double>((ref) {
  return ref.watch(audioPlayerServiceProvider).volumeStream;
});

/// Playback speed (0.5–2.0).
final speedProvider = StreamProvider<double>((ref) {
  return ref.watch(audioPlayerServiceProvider).speedStream;
});

/// Live queue state: track list, current index, shuffle, repeat.
final queueStateProvider = StreamProvider<QueueState>((ref) {
  return ref.watch(audioPlayerServiceProvider).queueStateStream;
});
