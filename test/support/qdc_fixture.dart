import 'dart:convert';

/// A Quran.com-shaped response for surah 1 (first three ayahs).
String qdcBody({
  int chapter = 1,
  String audio = 'https://example.com/qdc/1.mp3',
  List<Object?>? verses,
}) => jsonEncode({
  'audio_files': [
    {
      'chapter_id': chapter,
      'audio_url': audio,
      'verse_timings':
          verses ??
          [
            {
              'verse_key': '1:1',
              'timestamp_from': 0,
              'timestamp_to': 6090,
              'segments': [
                [1, 0, 580],
              ],
            },
            {'verse_key': '1:2', 'timestamp_from': 6090, 'timestamp_to': 11680},
            {
              'verse_key': '1:3',
              'timestamp_from': 11680,
              'timestamp_to': 16300,
            },
          ],
    },
  ],
});
