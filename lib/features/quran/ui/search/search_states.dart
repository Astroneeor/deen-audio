import 'package:flutter/material.dart';

import '../../../../core/text/arabic_search_text.dart';
import '../../../../core/theme/sakina_ornament.dart';
import '../../../../core/theme/sakina_tokens.dart';
import '../../../../shared/widgets/star_specks.dart';

/// Shown before anything is typed: what can be searched, and a few words to
/// start from.
class SearchHint extends StatelessWidget {
  const SearchHint({super.key, required this.onExample});

  /// Called with an example word when one is chosen.
  final ValueChanged<String> onExample;

  static const examples = ['mercy', 'patience', 'رحمة', 'الصبر'];

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return _Calm(
      title: 'Search the Quran',
      body: 'Type a word in English or Arabic. Vowel marks are optional.',
      extra: Wrap(
        spacing: SakinaShape.space2,
        runSpacing: SakinaShape.space2,
        alignment: WrapAlignment.center,
        children: [
          for (final word in examples)
            InkWell(
              onTap: () => onExample(word),
              borderRadius: SakinaShape.radius,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: sk.rule),
                  borderRadius: SakinaShape.radius,
                ),
                child: Text(
                  word,
                  style: containsArabic(word)
                      ? context.arabicText(14, color: sk.text)
                      : TextStyle(fontSize: SakinaType.sm, color: sk.text),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Shown when no ayah matches the search.
class SearchNoResults extends StatelessWidget {
  const SearchNoResults({super.key, required this.text});

  /// What was typed.
  final String text;

  @override
  Widget build(BuildContext context) => _Calm(
    title: 'No ayah matches “${text.trim()}”',
    body: 'Try fewer letters, another spelling, or the other language.',
  );
}

class _Calm extends StatelessWidget {
  const _Calm({required this.title, required this.body, this.extra});

  final String title;
  final String body;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return StarSpecks(
      seed: 23,
      density: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SakinaStar(size: 22, color: sk.brass),
            const SizedBox(height: SakinaShape.space4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.display(SakinaType.lg - 2),
            ),
            const SizedBox(height: SakinaShape.space2),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: SakinaType.sm, color: sk.textMuted),
            ),
            if (extra != null) ...[
              const SizedBox(height: SakinaShape.space5),
              extra!,
            ],
          ],
        ),
      ),
    );
  }
}

/// The key hints along the bottom of the search panel, and the result count.
class SearchFooter extends StatelessWidget {
  const SearchFooter({super.key, required this.count, this.keyHints = true});

  /// e.g. "12 ayahs"; null hides it.
  final String? count;

  /// The move / open / close key hints; off where there is no keyboard.
  final bool keyHints;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final style = TextStyle(fontSize: SakinaType.xs, color: sk.textMuted);
    // Arrows are icons: the bundled interface font has no arrow glyphs.
    Widget key(Object k) => Container(
      height: 18,
      alignment: Alignment.center,
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        border: Border.all(color: sk.rule),
        borderRadius: SakinaShape.radius,
      ),
      child: k is IconData
          ? Icon(k, size: 12, color: sk.textMuted)
          : Text('$k', style: style),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          if (keyHints) ...[
            key(Icons.arrow_upward),
            key(Icons.arrow_downward),
            Text('move', style: style),
            const SizedBox(width: SakinaShape.space4),
            key('Enter'),
            Text('open', style: style),
            const SizedBox(width: SakinaShape.space4),
            key('Esc'),
            Text('close', style: style),
          ],
          const Spacer(),
          if (count != null) Text(count!, style: style),
        ],
      ),
    );
  }
}
