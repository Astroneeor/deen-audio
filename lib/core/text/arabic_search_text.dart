/// Arabic text folding for the Quran search index.
///
/// Used ONLY to build the search index and to read search queries. The
/// displayed Quran text always comes unchanged from the bundled Tanzil data.
library;

const _daggerAlef = 0x0670;
const _alef = 0x0627;

/// Characters dropped entirely: tashkeel (fathatan … sukun, maddah, hamza
/// above/below), tatweel, and the Quranic annotation marks of the Uthmani
/// script (small high letters, waqf signs, small waw/yeh, sajdah, stops).
bool _isDropped(int c) =>
    (c >= 0x064B && c <= 0x065F) ||
    c == 0x0640 ||
    (c >= 0x06D6 && c <= 0x06ED) ||
    (c >= 0x08D3 && c <= 0x08FF);

/// Letter variants folded to one search form.
const _fold = <int, int>{
  0x0623: _alef, // أ
  0x0625: _alef, // إ
  0x0622: _alef, // آ
  0x0671: _alef, // ٱ alef wasla
  0x0649: 0x064A, // ى → ي
  0x0629: 0x0647, // ة → ه
  0x0624: 0x0648, // ؤ → و
  0x0626: 0x064A, // ئ → ي
};

/// True if [s] contains any letter of the Arabic block.
bool containsArabic(String s) =>
    s.runes.any((c) => c >= 0x0600 && c <= 0x06FF);

String _normalize(String s, {required bool daggerAsAlef}) {
  final out = StringBuffer();
  for (final c in s.runes) {
    if (c == _daggerAlef) {
      if (daggerAsAlef) out.writeCharCode(_alef);
    } else if (!_isDropped(c)) {
      out.writeCharCode(_fold[c] ?? c);
    }
  }
  return out.toString();
}

/// Folds [s] for searching: no tashkeel or Quranic marks, one alef, ى→ي,
/// ة→ه, ؤ→و, ئ→ي. The dagger (superscript) alef is dropped. Non-Arabic
/// characters pass through unchanged. Idempotent.
String normalizeArabic(String s) => _normalize(s, daggerAsAlef: false);

/// The forms one Arabic [word] is indexed under, so a search finds it whether
/// the user types the common or the Uthmani spelling, and with or without an
/// attached و / ف / بِ / كَ / لِ or the article:
///
/// * the folded word (dagger alef dropped: ٱلرَّحْمَـٰنِ → الرحمن);
/// * the folded word with the dagger alef as ا (ٱلْعَـٰلَمِينَ → العالمين);
/// * those words without proclitics (والذين → الذين → ذين, بالله → الله,
///   لله → الله).
///
/// No form is shorter than two letters. A word that is only a mark (a waqf
/// sign) has no forms.
Set<String> arabicIndexForms(String word) {
  final forms = <String>{};
  void add(String w) {
    if (w.length < 2 || !forms.add(w)) return;
    if (w.startsWith('لل') && w.length >= 3) {
      // li + al: لله → الله, للذين → الذين
      add('ا$w');
      add('ا${w.substring(1)}');
    }
    if (w.startsWith('ال')) add(w.substring(2));
    final first = w[0];
    if (first == 'و' || first == 'ف') add(w.substring(1));
    if ((first == 'ب' || first == 'ك' || first == 'ل') &&
        w.startsWith('ال', 1)) {
      add(w.substring(1));
    }
  }

  add(_normalize(word, daggerAsAlef: false).trim());
  add(_normalize(word, daggerAsAlef: true).trim());
  return forms;
}

/// The text stored in the Arabic column of the search index for one ayah:
/// every index form of every word, separated by spaces.
String arabicIndexText(String ayahText) => [
      for (final word in ayahText.split(' ')) ...arabicIndexForms(word),
    ].join(' ');
