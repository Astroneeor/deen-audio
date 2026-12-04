import 'package:just_audio/just_audio.dart';

import 'track_location.dart';

/// Abstraction between a track reference and just_audio's [AudioSource]:
/// a file on this device, or a URL that is streamed.
abstract class TrackSource {
  const TrackSource();

  /// The source for a `Track.filePath`: remote for an http(s) URL, local
  /// for anything else. Local-vs-remote is decided here and nowhere else.
  factory TrackSource.of(String location) => isRemoteAudio(location)
      ? RemoteTrackSource(location.trim())
      : LocalTrackSource(location);

  Future<AudioSource> toAudioSource();
}

/// A track sourced from the local filesystem.
class LocalTrackSource implements TrackSource {
  final String filePath;

  const LocalTrackSource(this.filePath);

  @override
  Future<AudioSource> toAudioSource() async {
    return AudioSource.uri(Uri.file(filePath));
  }
}

/// A track streamed from an http(s) URL (a catalog recitation that is not
/// downloaded). Only ever played because the user pressed play.
class RemoteTrackSource implements TrackSource {
  final String url;

  const RemoteTrackSource(this.url);

  @override
  Future<AudioSource> toAudioSource() async {
    return AudioSource.uri(Uri.parse(url));
  }
}
