/// Plain text from the light HTML Quran Foundation uses in translations and
/// tafsir: footnote markers (`<sup foot_note=…>1</sup>`) are dropped,
/// paragraph and line breaks become newlines, other tags are removed and
/// the common entities decoded. The words themselves are kept as given.
String qfPlainText(String html) {
  var s = html
      .replaceAll(RegExp(r'<sup[^>]*>.*?</sup>', dotAll: true), '')
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</(p|div|h[1-6]|li)>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'<[^>]+>'), '');
  s = s.replaceAllMapped(RegExp(r'&(#\d+|#x[0-9a-fA-F]+|[a-z]+);'), (m) {
    final e = m.group(1)!;
    if (e.startsWith('#x')) {
      return String.fromCharCode(int.parse(e.substring(2), radix: 16));
    }
    if (e.startsWith('#')) {
      return String.fromCharCode(int.parse(e.substring(1)));
    }
    return switch (e) {
      'amp' => '&',
      'lt' => '<',
      'gt' => '>',
      'quot' => '"',
      'apos' => "'",
      'nbsp' => ' ',
      _ => m.group(0)!,
    };
  });
  return s
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

/// Whether [text] starts with Arabic script (so it reads right to left).
bool startsArabic(String text) {
  for (final r in text.runes) {
    if (r >= 0x0600 && r <= 0x06FF || r >= 0x0750 && r <= 0x077F) return true;
    if (r >= 0x41 && r <= 0x7A) return false;
  }
  return false;
}
