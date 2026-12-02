import '../../../core/text/arabic_search_text.dart';

/// A search typed by the user, split into Arabic and Latin terms.
///
/// Arabic terms are folded with [normalizeArabic] (the index holds the same
/// folded forms), Latin terms are lowercased. Each term is matched as a word
/// prefix, so results appear while a word is still being typed. Terms shorter
/// than two letters are dropped: they would match nearly every ayah.
class QuranSearchQuery {
  const QuranSearchQuery._(this.arabicTerms, this.latinTerms, this._order);

  final List<String> arabicTerms;
  final List<String> latinTerms;

  /// (isArabic, term) in the order typed, for the FTS expression.
  final List<(bool, String)> _order;

  static final _separators = RegExp(r'[^\p{L}\p{N}\p{M}]+', unicode: true);
  static final _nonLetters = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  static const minTermLength = 2;

  factory QuranSearchQuery.parse(String input) {
    final order = <(bool, String)>[];
    for (final raw in input.split(_separators)) {
      if (raw.isEmpty) continue;
      final arabic = containsArabic(raw);
      final folded = arabic ? normalizeArabic(raw) : raw.toLowerCase();
      for (final term in folded.split(_nonLetters)) {
        if (term.length >= minTermLength) order.add((arabic, term));
      }
    }
    return QuranSearchQuery._(
      [
        for (final (a, t) in order)
          if (a) t,
      ],
      [
        for (final (a, t) in order)
          if (!a) t,
      ],
      order,
    );
  }

  bool get isEmpty => _order.isEmpty;

  /// Equal when the terms are: extra spaces or punctuation do not re-search.
  @override
  bool operator ==(Object other) =>
      other is QuranSearchQuery && other.toFtsMatch() == toFtsMatch();

  @override
  int get hashCode => toFtsMatch().hashCode;

  /// The FTS5 MATCH expression: every term must match, Arabic terms in the
  /// `arabic` column and Latin terms in [latinColumn] (`translation` for the
  /// Quran index, `english` for hadith), each as a prefix. Terms hold only
  /// letters and digits, so quoting cannot be broken.
  String toFtsMatch({String latinColumn = 'translation'}) => [
    for (final (arabic, term) in _order)
      '${arabic ? 'arabic' : latinColumn} : "$term"*',
  ].join(' AND ');
}
