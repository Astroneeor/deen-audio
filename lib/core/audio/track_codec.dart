import '../models/track.dart';

/// JSON form of a queued [Track], for the saved playback session. Favourite
/// and last-played state are not kept: they live in the Library.
Map<String, Object?> trackToJson(Track t) => {
  'id': t.id,
  'title': t.title,
  'artist': t.artist,
  'type': t.type.name,
  'path': t.filePath,
  'ms': t.duration,
  'surah': t.surahNumber,
  'key': t.trackKey,
  'source': t.source.name,
};

/// Reads [trackToJson]'s output; null for anything damaged.
Track? trackFromJson(Object? json) {
  if (json is! Map) return null;
  final title = json['title'], path = json['path'];
  if (title is! String || path is! String || path.isEmpty) return null;
  T pick<T extends Enum>(List<T> values, Object? name, T fallback) =>
      values.where((v) => v.name == name).firstOrNull ?? fallback;
  final id = json['id'], ms = json['ms'], artist = json['artist'];
  final surah = json['surah'], key = json['key'];
  return Track()
    ..id = id is int ? id : 0
    ..title = title
    ..artist = artist is String ? artist : null
    ..type = pick(TrackType.values, json['type'], TrackType.nasheed)
    ..filePath = path
    ..duration = ms is int ? ms : 0
    ..surahNumber = surah is String ? surah : null
    ..trackKey = key is String ? key : ''
    ..source = pick(
      TrackSourceKind.values,
      json['source'],
      TrackSourceKind.scanned,
    );
}

/// The key a track's resume position is saved under: its Library key, or
/// its path for a track that was never stored.
String resumeKeyOf(Track t) =>
    t.trackKey.isNotEmpty ? t.trackKey : 'path:${t.filePath}';
