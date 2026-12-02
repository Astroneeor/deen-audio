import 'package:flutter/foundation.dart';

import '../../../core/text/arabic_search_text.dart';

/// A run of displayed text, marked when it matches the search.
///
/// Joining the [text] of all spans gives back the original string exactly
/// (except after [excerpt], which drops a leading part).
@immutable
class HighlightSpan {
  const HighlightSpan(this.text, {this.isMatch = false});

  final String text;
  final bool isMatch;

  @override
  bool operator ==(Object other) =>
      other is HighlightSpan && other.text == text && other.isMatch == isMatch;

  @override
  int get hashCode => Object.hash(text, isMatch);

  @override
  String toString() => isMatch ? '[$text]' : text;
}

class _SpanBuilder {
  final spans = <HighlightSpan>[];
  final _plain = StringBuffer();

  void plain(String s) => _plain.write(s);

  void match(String s) {
    _flush();
    spans.add(HighlightSpan(s, isMatch: true));
  }

  List<HighlightSpan> build() {
    _flush();
    return spans.isEmpty ? const [HighlightSpan('')] : spans;
  }

  void _flush() {
    if (_plain.isEmpty) return;
    spans.add(HighlightSpan(_plain.toString()));
    _plain.clear();
  }
}

/// Marks every whole Arabic word of [text] that the index would match for
/// one of the folded [terms]. Whole words are marked so Arabic letters keep
/// joining; the characters themselves are never changed.
List<HighlightSpan> highlightArabic(String text, List<String> terms) {
  final b = _SpanBuilder();
  final words = text.split(' ');
  for (var i = 0; i < words.length; i++) {
    if (i > 0) b.plain(' ');
    final word = words[i];
    final hit =
        terms.isNotEmpty &&
        arabicIndexForms(word).any((f) => terms.any(f.startsWith));
    hit ? b.match(word) : b.plain(word);
  }
  return b.build();
}

final _latinWord = RegExp(r'[\p{L}\p{N}]+', unicode: true);

const _latinFold = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ä': 'a',
  'ã': 'a',
  'å': 'a',
  'ā': 'a',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ē': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ī': 'i',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'ö': 'o',
  'õ': 'o',
  'ō': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ū': 'u',
  'ç': 'c',
  'ñ': 'n',
  'ṣ': 's',
  'ṭ': 't',
  'ḥ': 'h',
  'ḍ': 'd',
  'ẓ': 'z',
};

String _foldLatin(String w) =>
    w.toLowerCase().split('').map((c) => _latinFold[c] ?? c).join();

/// Marks, in each word of [text], the prefix matched by one of the
/// lowercase [terms] (case and common Latin accents ignored).
List<HighlightSpan> highlightLatin(String text, List<String> terms) {
  final b = _SpanBuilder();
  var at = 0;
  for (final m in _latinWord.allMatches(text)) {
    b.plain(text.substring(at, m.start));
    final word = m.group(0)!;
    final folded = _foldLatin(word);
    var len = 0;
    for (final t in terms) {
      if (t.length > len &&
          folded.length == word.length &&
          folded.startsWith(t)) {
        len = t.length;
      }
    }
    if (len > 0) {
      b.match(word.substring(0, len));
      b.plain(word.substring(len));
    } else {
      b.plain(word);
    }
    at = m.end;
  }
  b.plain(text.substring(at));
  return b.build();
}

/// Drops the start of long text so the first match sits at most about
/// [lead] characters in, cutting only at a space and prefixing "… ".
/// The end is left to the widget's line limit.
List<HighlightSpan> excerpt(List<HighlightSpan> spans, {int lead = 60}) {
  var offset = 0;
  for (final s in spans) {
    if (s.isMatch) break;
    offset += s.text.length;
  }
  if (offset <= lead || offset == spans.fold(0, (n, s) => n + s.text.length)) {
    return spans;
  }
  final full = spans.map((s) => s.text).join();
  final cut = full.indexOf(' ', offset - lead);
  if (cut < 0 || cut >= offset) return spans;
  final out = <HighlightSpan>[const HighlightSpan('… ')];
  var pos = 0;
  for (final s in spans) {
    final end = pos + s.text.length;
    if (end > cut + 1) {
      final start = (cut + 1 - pos).clamp(0, s.text.length);
      out.add(HighlightSpan(s.text.substring(start), isMatch: s.isMatch));
    }
    pos = end;
  }
  return out;
}
