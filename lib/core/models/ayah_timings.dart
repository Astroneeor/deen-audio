import 'dart:convert';

/// Where one ayah sits in a full-surah recording, in milliseconds.
class AyahSpan {
  const AyahSpan(this.ayah, this.fromMs, this.toMs);

  final int ayah;
  final int fromMs;
  final int toMs;
}

/// Per-ayah timings for one full-surah recording, so the reader can tell
/// which ayah is being recited at a playback position. Stored beside the
/// audio as `<file>.timings.json` (see [encode] for the format).
class AyahTimings {
  /// [spans] must be in ayah order with non-decreasing start times.
  AyahTimings({required this.surahNumber, required List<AyahSpan> spans})
    : spans = List.unmodifiable(spans);

  static const format = 'deen-audio-ayah-timings';
  static const version = 1;

  final int surahNumber;
  final List<AyahSpan> spans;

  /// The ayah being recited at [position]: the last ayah that has started.
  /// Before the first ayah starts (an opening pause) it is the first ayah;
  /// null only when there are no spans.
  int? ayahAt(Duration position) {
    if (spans.isEmpty) return null;
    final ms = position.inMilliseconds;
    var lo = 0, hi = spans.length - 1, found = 0;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (spans[mid].fromMs <= ms) {
        found = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return spans[found].ayah;
  }

  /// Where [ayah] starts, or null if these timings do not cover it.
  Duration? startOf(int ayah) {
    for (final s in spans) {
      if (s.ayah == ayah) return Duration(milliseconds: s.fromMs);
    }
    return null;
  }

  /// `{"format": "deen-audio-ayah-timings", "version": 1, "surah": n,
  /// "ayahs": [[ayah, fromMs, toMs], ...]}`.
  String encode() => jsonEncode({
    'format': format,
    'version': version,
    'surah': surahNumber,
    'ayahs': [
      for (final s in spans) [s.ayah, s.fromMs, s.toMs],
    ],
  });

  /// Parses [encode]'s output. Throws [FormatException] for anything else:
  /// another format or version, a surah outside 1–114, or spans that are not
  /// whole numbers, out of ayah order or going back in time.
  static AyahTimings decode(String json) {
    final root = jsonDecode(json);
    if (root is! Map<String, dynamic> ||
        root['format'] != format ||
        root['version'] != version) {
      throw const FormatException('Not an ayah timings file');
    }
    final surah = root['surah'];
    final rows = root['ayahs'];
    if (surah is! int || surah < 1 || surah > 114 || rows is! List) {
      throw const FormatException('Ayah timings: bad surah or ayahs');
    }
    final spans = <AyahSpan>[];
    for (final row in rows) {
      if (row is! List || row.length != 3 || row.any((v) => v is! int)) {
        throw const FormatException('Ayah timings: bad row');
      }
      spans.add(AyahSpan(row[0] as int, row[1] as int, row[2] as int));
    }
    return validated(surah, spans);
  }

  /// Builds timings after checking [spans]: ayah numbers strictly
  /// increasing from 1, start times never negative or going back, and each
  /// end at or after its start.
  static AyahTimings validated(int surah, List<AyahSpan> spans) {
    var lastAyah = 0, lastFrom = 0;
    for (final s in spans) {
      if (s.ayah <= lastAyah ||
          s.fromMs < lastFrom ||
          s.fromMs < 0 ||
          s.toMs < s.fromMs) {
        throw FormatException('Ayah timings: ayah ${s.ayah} out of order');
      }
      lastAyah = s.ayah;
      lastFrom = s.fromMs;
    }
    return AyahTimings(surahNumber: surah, spans: spans);
  }
}
