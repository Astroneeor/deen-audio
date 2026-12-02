// Ayah timings: lookup by position, the saved format, and parsing the
// Quran.com recitation response.
import 'dart:convert';

import 'package:deen_audio/core/models/ayah_timings.dart';
import 'package:deen_audio/features/downloads/data/qdc_timings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/qdc_fixture.dart';

final _audio = Uri.parse('https://example.com/qdc/1.mp3');

AyahTimings _sample() => AyahTimings(
  surahNumber: 1,
  spans: const [
    AyahSpan(1, 400, 6090),
    AyahSpan(2, 6090, 11680),
    AyahSpan(3, 11680, 16300),
  ],
);

void main() {
  group('AyahTimings', () {
    test('ayahAt gives the last ayah that has started', () {
      final t = _sample();
      expect(t.ayahAt(Duration.zero), 1, reason: 'opening pause');
      expect(t.ayahAt(const Duration(milliseconds: 6089)), 1);
      expect(t.ayahAt(const Duration(milliseconds: 6090)), 2);
      expect(t.ayahAt(const Duration(seconds: 12)), 3);
      expect(t.ayahAt(const Duration(minutes: 5)), 3, reason: 'after the end');
    });

    test('ayahAt is null without spans', () {
      expect(
        AyahTimings(surahNumber: 1, spans: const []).ayahAt(Duration.zero),
        isNull,
      );
    });

    test('startOf gives an ayah start, null when not covered', () {
      final t = _sample();
      expect(t.startOf(2), const Duration(milliseconds: 6090));
      expect(t.startOf(7), isNull);
    });

    test('encode and decode round-trip', () {
      final back = AyahTimings.decode(_sample().encode());
      expect(back.surahNumber, 1);
      expect(back.spans.map((s) => [s.ayah, s.fromMs, s.toMs]), [
        [1, 400, 6090],
        [2, 6090, 11680],
        [3, 11680, 16300],
      ]);
    });

    test('decode rejects other formats and damaged files', () {
      Map<String, Object?> good() =>
          jsonDecode(_sample().encode()) as Map<String, Object?>;
      String with_(void Function(Map<String, Object?>) edit) {
        final m = good();
        edit(m);
        return jsonEncode(m);
      }

      expect(() => AyahTimings.decode('[]'), throwsFormatException);
      expect(() => AyahTimings.decode('not json'), throwsFormatException);
      expect(
        () => AyahTimings.decode(with_((m) => m['version'] = 2)),
        throwsFormatException,
      );
      expect(
        () => AyahTimings.decode(with_((m) => m['surah'] = 115)),
        throwsFormatException,
      );
      expect(
        () => AyahTimings.decode(
          with_(
            (m) => m['ayahs'] = [
              [2, 0, 10],
              [1, 10, 20],
            ],
          ),
        ),
        throwsFormatException,
        reason: 'ayahs out of order',
      );
      expect(
        () => AyahTimings.decode(
          with_(
            (m) => m['ayahs'] = [
              [1, 50, 60],
              [2, 10, 20],
            ],
          ),
        ),
        throwsFormatException,
        reason: 'time going back',
      );
      expect(
        () => AyahTimings.decode(
          with_(
            (m) => m['ayahs'] = [
              [1, 0.5, 60],
            ],
          ),
        ),
        throwsFormatException,
      );
    });
  });

  group('parseQdcTimings', () {
    test('reads verse timings and ignores word segments', () {
      final t = parseQdcTimings(qdcBody(), surah: 1, audioUrl: _audio);
      expect(t.surahNumber, 1);
      expect(t.spans.map((s) => s.ayah), [1, 2, 3]);
      expect(t.startOf(3), const Duration(milliseconds: 11680));
      expect(t.spans.last.toMs, 16300);
    });

    test('rejects timings for another surah', () {
      expect(
        () => parseQdcTimings(qdcBody(chapter: 2), surah: 1),
        throwsFormatException,
      );
    });

    test('rejects timings that describe a different recording', () {
      expect(
        () => parseQdcTimings(
          qdcBody(audio: 'https://example.com/other.mp3'),
          surah: 1,
          audioUrl: _audio,
        ),
        throwsFormatException,
      );
    });

    test('rejects malformed verse timings', () {
      for (final verses in <List<Object?>>[
        [],
        [
          {'verse_key': '2:1', 'timestamp_from': 0, 'timestamp_to': 5},
        ],
        [
          {'verse_key': '1:x', 'timestamp_from': 0, 'timestamp_to': 5},
        ],
        [
          {'verse_key': '1:1', 'timestamp_from': '0', 'timestamp_to': 5},
        ],
        ['1:1'],
      ]) {
        expect(
          () => parseQdcTimings(qdcBody(verses: verses), surah: 1),
          throwsFormatException,
          reason: '$verses',
        );
      }
      expect(() => parseQdcTimings('{}', surah: 1), throwsFormatException);
    });
  });
}
