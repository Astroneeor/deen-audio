import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/track.dart';
import 'audio_engine.dart';
import 'track_location.dart';

/// Why there is no sound.
enum PlaybackErrorKind {
  /// A file on this device could not be opened (moved, drive unplugged).
  cannotOpen,

  /// A streamed track could not be opened (offline, 404).
  cannotStream,

  /// No audio backend at all (libmpv is not installed).
  engineMissing,

  /// The platform refused to start playback (browser autoplay policy).
  refused,

  /// Playback broke off part-way (connection lost, file went away).
  stopped,
}

/// The last thing that kept playback from starting or going on, for one calm
/// line in the player bar. Cleared by the next successful load or start.
@immutable
class PlaybackError {
  const PlaybackError(this.kind, {this.title, this.remote = false});

  /// For a failed load of [track].
  factory PlaybackError.forLoad(Track? track, Object error) {
    final remote = track != null && isRemoteAudio(track.filePath);
    final kind = error is EngineLoadException || error is TimeoutException
        ? (remote
              ? PlaybackErrorKind.cannotStream
              : PlaybackErrorKind.cannotOpen)
        : PlaybackErrorKind.engineMissing;
    return PlaybackError(kind, title: track?.title, remote: remote);
  }

  /// For playback of [track] that broke off part-way.
  factory PlaybackError.forBreak(Track? track) => PlaybackError(
    PlaybackErrorKind.stopped,
    title: track?.title,
    remote: track != null && isRemoteAudio(track.filePath),
  );

  final PlaybackErrorKind kind;

  /// Title of the track concerned, when there is one.
  final String? title;

  /// Whether that track was being streamed.
  final bool remote;

  /// One line for the player bar.
  String message({TargetPlatform? platform, bool isWeb = kIsWeb}) {
    final name = title ?? 'this track';
    return switch (kind) {
      PlaybackErrorKind.cannotOpen =>
        "Couldn't open $name. The file may have been moved.",
      PlaybackErrorKind.cannotStream =>
        "Couldn't stream $name. Check the connection and press play.",
      PlaybackErrorKind.engineMissing =>
        (platform ?? defaultTargetPlatform) == TargetPlatform.linux && !isWeb
            ? 'Nothing can play yet. Install libmpv2, then restart Deen Audio.'
            : "The audio engine didn't start, so nothing can play.",
      PlaybackErrorKind.refused =>
        isWeb
            ? 'The browser held playback back. Press play to start.'
            : "Playback couldn't start. Press play to try again.",
      PlaybackErrorKind.stopped =>
        remote
            ? 'Streaming stopped. Check the connection and press play.'
            : "Playback stopped: $name couldn't be read.",
    };
  }

  @override
  bool operator ==(Object other) =>
      other is PlaybackError &&
      other.kind == kind &&
      other.title == title &&
      other.remote == remote;

  @override
  int get hashCode => Object.hash(kind, title, remote);
}

/// Whether the platform lets the app set the volume. iOS browsers ignore it
/// (the hardware buttons are the only volume there), so the volume slider,
/// mute and fades do nothing.
bool platformHonoursVolume({bool isWeb = kIsWeb, TargetPlatform? platform}) =>
    !(isWeb && (platform ?? defaultTargetPlatform) == TargetPlatform.iOS);
