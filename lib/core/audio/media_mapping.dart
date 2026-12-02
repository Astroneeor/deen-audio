import 'package:audio_service/audio_service.dart';

import '../models/track.dart';
import 'audio_engine.dart';
import 'queue_manager.dart';

/// The OS media item for [t]. Its id is the file path: the Library uses it
/// to mark the playing row.
MediaItem mediaItemFor(Track t) => MediaItem(
  id: t.filePath,
  title: t.title,
  artist: t.artist,
  duration: t.duration > 0 ? Duration(milliseconds: t.duration) : null,
);

/// The OS playback state for an engine [s]napshot.
PlaybackState playbackStateFor(EngineSnapshot s, QueueState q) => PlaybackState(
  controls: [
    MediaControl.skipToPrevious,
    if (s.playing) MediaControl.pause else MediaControl.play,
    MediaControl.skipToNext,
  ],
  systemActions: const {
    MediaAction.seek,
    MediaAction.seekForward,
    MediaAction.seekBackward,
  },
  processingState: switch (s.processing) {
    EngineProcessing.idle => AudioProcessingState.idle,
    EngineProcessing.loading => AudioProcessingState.loading,
    EngineProcessing.buffering => AudioProcessingState.buffering,
    EngineProcessing.ready => AudioProcessingState.ready,
    EngineProcessing.completed => AudioProcessingState.completed,
  },
  playing: s.playing,
  updatePosition: s.position,
  bufferedPosition: s.bufferedPosition,
  speed: s.speed,
  queueIndex: q.queue.isEmpty ? null : q.currentIndex,
  shuffleMode: q.shuffleEnabled
      ? AudioServiceShuffleMode.all
      : AudioServiceShuffleMode.none,
  repeatMode: switch (q.repeatMode) {
    RepeatMode.none => AudioServiceRepeatMode.none,
    RepeatMode.one => AudioServiceRepeatMode.one,
    RepeatMode.all => AudioServiceRepeatMode.all,
  },
);

/// The engine's state right now.
EngineSnapshot snapshotOf(AudioEngine e) => EngineSnapshot(
  playing: e.playing,
  processing: e.processing,
  position: e.position,
  bufferedPosition: e.bufferedPosition,
  speed: e.speed,
);

/// Our [RepeatMode] for an OS repeat mode (group counts as all).
RepeatMode repeatModeFrom(AudioServiceRepeatMode m) => switch (m) {
  AudioServiceRepeatMode.none => RepeatMode.none,
  AudioServiceRepeatMode.one => RepeatMode.one,
  AudioServiceRepeatMode.all || AudioServiceRepeatMode.group => RepeatMode.all,
};

/// The engine loop that plays [mode] gaplessly.
EngineLoop engineLoopFor(RepeatMode mode) => switch (mode) {
  RepeatMode.none => EngineLoop.off,
  RepeatMode.one => EngineLoop.one,
  RepeatMode.all => EngineLoop.all,
};

/// Playback speeds offered: 0.5–2.0× in 0.05 steps.
const minSpeed = 0.5, maxSpeed = 2.0, speedStep = 0.05;

/// [speed] clamped to the offered range and rounded to a 0.05 step.
double normalizeSpeed(double speed) {
  final clamped = speed.clamp(minSpeed, maxSpeed);
  // Whole hundredths, so 1.15 is exactly 1.15 and not 1.1500000000000001.
  return (clamped / speedStep).round() * 5 / 100;
}
