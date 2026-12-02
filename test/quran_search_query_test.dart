import 'package:deen_audio/features/quran/data/search_highlight.dart';
import 'package:deen_audio/features/quran/data/search_query.dart';
import 'package:flutter_test/flutter_test.dart';

String _marked(List<HighlightSpan> spans) =>
    spans.map((s) => s.isMatch ? '[${s.text}]' : s.text).join();

void main() {
  group('QuranSearchQuery.parse', () {
    test('empty and one-letter input is empty', () {
      expect(QuranSearchQuery.parse('').isEmpty, isTrue);
      expect(QuranSearchQuery.parse('   ').isEmpty, isTrue);
      expect(QuranSearchQuery.parse('a').isEmpty, isTrue);
      expect(QuranSearchQuery.parse('"*()').isEmpty, isTrue);
    });

    test('splits Latin words, lowercases, drops punctuation', () {
      final q = QuranSearchQuery.parse('  Lord, of the "Worlds"* ');
      expect(q.latinTerms, ['lord', 'of', 'the', 'worlds']);
      expect(q.arabicTerms, isEmpty);
    });

    test('folds Arabic terms so diacritics and spelling do not matter', () {
      final q = QuranSearchQuery.parse('ٱلرَّحْمَـٰنِ رحمة');
      expect(q.arabicTerms, ['الرحمن', 'رحمه']);
    });

    test('builds a column-scoped prefix FTS5 expression', () {
      expect(
        QuranSearchQuery.parse('mercy رحمة').toFtsMatch(),
        'translation : "mercy"* AND arabic : "رحمه"*',
      );
    });
  });

  group('highlightLatin', () {
    test('marks the matched prefix of each matching word', () {
      final spans = highlightLatin(
        'The Entirely Merciful, the merciless',
        const ['merc', 'the'],
      );
      expect(_marked(spans), '[The] Entirely [Merc]iful, [the] [merc]iless');
    });

    test('ignores Latin diacritics when matching', () {
      expect(
        _marked(highlightLatin('between Ṣafā and', const ['safa'])),
        'between [Ṣafā] and',
      );
    });

    test('no terms means no marks', () {
      expect(highlightLatin('abc', const []).single.isMatch, isFalse);
    });
  });

  group('highlightArabic', () {
    test('marks whole words whose folded forms match, text unchanged', () {
      const ayah = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';
      final spans = highlightArabic(ayah, const ['الرحم']);
      expect(spans.map((s) => s.text).join(), ayah);
      expect(_marked(spans), 'بِسْمِ ٱللَّهِ [ٱلرَّحْمَـٰنِ] ٱلرَّحِيمِ');
    });

    test('matches a word with an attached proclitic', () {
      final spans = highlightArabic('وَٱلَّذِينَ ءَامَنُوا۟', const ['الذين']);
      expect(spans.first.isMatch, isTrue);
    });
  });

  group('excerpt', () {
    test('keeps short text whole', () {
      final spans = highlightLatin('short text here', const ['text']);
      expect(excerpt(spans, lead: 20), spans);
    });

    test('starts a long text a few words before the first match', () {
      final long = '${List.filled(40, 'word').join(' ')} mercy end';
      final cut = excerpt(highlightLatin(long, const ['mercy']), lead: 20);
      final text = cut.map((s) => s.text).join();
      expect(text.startsWith('… '), isTrue);
      expect(text.indexOf('mercy'), lessThanOrEqualTo(24));
      expect(text.endsWith('mercy end'), isTrue);
      // Whole words only: the cut never splits a word.
      expect(text.substring(2).split(' ').first, 'word');
    });
  });
}
