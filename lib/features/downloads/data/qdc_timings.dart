import 'dart:convert';

import '../../../core/models/ayah_timings.dart';

/// Parses a Quran.com recitation response
/// (`/api/qdc/audio/reciters/<id>/audio_files?chapter=<n>&segments=true`)
/// into [AyahTimings] for [surah].
///
/// The response must name exactly one file for [surah] whose `audio_url` is
/// [audioUrl] (the timings describe that recording and no other), and give
/// `verse_timings` with `verse_key` `"<surah>:<ayah>"` and whole-millisecond
/// `timestamp_from` / `timestamp_to`. Word segments are ignored. Throws
/// [FormatException] otherwise.
AyahTimings parseQdcTimings(String body, {required int surah, Uri? audioUrl}) {
  final root = jsonDecode(body);
  final files = root is Map<String, dynamic> ? root['audio_files'] : null;
  if (files is! List || files.length != 1 || files.single is! Map) {
    throw const FormatException('Expected one audio file');
  }
  final file = files.single as Map<String, dynamic>;
  if (file['chapter_id'] != surah) {
    throw FormatException('Timings are not for surah $surah');
  }
  if (audioUrl != null && file['audio_url'] != audioUrl.toString()) {
    throw const FormatException('Timings describe a different recording');
  }
  final verses = file['verse_timings'];
  if (verses is! List || verses.isEmpty) {
    throw const FormatException('No verse timings');
  }
  final spans = <AyahSpan>[];
  for (final v in verses) {
    if (v is! Map<String, dynamic>) {
      throw const FormatException('Bad verse timing');
    }
    final key = v['verse_key'];
    final from = v['timestamp_from'];
    final to = v['timestamp_to'];
    final parts = key is String ? key.split(':') : const <String>[];
    final ayah = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (parts.length != 2 ||
        int.tryParse(parts[0]) != surah ||
        ayah == null ||
        from is! int ||
        to is! int) {
      throw FormatException('Bad verse timing "$key"');
    }
    spans.add(AyahSpan(ayah, from, to));
  }
  return AyahTimings.validated(surah, spans);
}
