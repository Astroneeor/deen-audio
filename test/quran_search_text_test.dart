import 'package:deen_audio/core/text/arabic_search_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeArabic', () {
    test('strips tashkeel, tatweel and dagger alef', () {
      // Al-Fatiha 1:1 "ar-Rahman" as written in the Tanzil Uthmani text.
      expect(normalizeArabic('ٱلرَّحْمَـٰنِ'), 'الرحمن');
    });

    test('folds alef forms, alef maqsura, taa marbuta, hamza seats', () {
      expect(normalizeArabic('أإآٱ'), 'اااا');
      expect(normalizeArabic('هدى'), 'هدي');
      expect(normalizeArabic('رحمة'), 'رحمه');
      expect(normalizeArabic('مؤمن'), 'مومن');
      expect(normalizeArabic('شيئا'), 'شييا');
    });

    test('drops Quranic annotation marks (waqf, small letters, sajdah)', () {
      expect(normalizeArabic('قَالُوا۟ ۚ'), 'قالوا ');
      expect(normalizeArabic('۩'), '');
      expect(normalizeArabic('إِبْرَٰهِـۧمَ'), 'ابرهم');
    });

    test('leaves Latin text and spacing untouched', () {
      expect(normalizeArabic('Lord of the worlds'), 'Lord of the worlds');
    });

    test('is idempotent', () {
      const s = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';
      expect(normalizeArabic(normalizeArabic(s)), normalizeArabic(s));
    });
  });

  group('arabicIndexForms', () {
    test('includes the dagger-alef spelling as a plain alef', () {
      // "al-'alamin": Uthmani writes the long a as a dagger alef.
      expect(
        arabicIndexForms('ٱلْعَـٰلَمِينَ'),
        containsAll(['العلمين', 'العالمين']),
      );
    });

    test('adds forms without attached waw/fa/bi and the article', () {
      final forms = arabicIndexForms('وَٱلَّذِينَ');
      expect(forms, containsAll(['والذين', 'الذين', 'ذين']));
      expect(arabicIndexForms('بِٱللَّهِ'), containsAll(['بالله', 'الله']));
    });

    test('reads li+al as the article and never leaves a single letter', () {
      expect(arabicIndexForms('لِلَّهِ'), contains('الله'));
      for (final f in arabicIndexForms('فِى')) {
        expect(f.length, greaterThanOrEqualTo(2));
      }
    });

    test('returns nothing for a bare annotation mark', () {
      expect(arabicIndexForms('ۚ'), isEmpty);
    });
  });

  test('arabicIndexText joins the forms of every word', () {
    final text = arabicIndexText('بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ');
    final words = text.split(' ');
    expect(words, containsAll(['بسم', 'الله', 'الرحمن', 'الرحمان', 'رحيم']));
  });

  test('containsArabic', () {
    expect(containsArabic('mercy'), isFalse);
    expect(containsArabic('رحمة'), isTrue);
  });
}
