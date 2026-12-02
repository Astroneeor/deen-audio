import 'package:flutter/material.dart';

import '../../../../core/models/ayah_search_hit.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/sakina_tokens.dart';
import '../../data/search_highlight.dart';
import '../../data/search_query.dart';

/// One search result: surah name and ayah reference, then the Arabic text
/// and translation with the matched words marked in malachite.
///
/// Long ayahs start a few words before the first match ("… "); the words
/// shown are always the bundled text, unchanged.
class SearchResultTile extends StatelessWidget {
  const SearchResultTile({
    super.key,
    required this.hit,
    required this.query,
    required this.selected,
    required this.onTap,
    required this.onHover,
  });

  final AyahSearchHit hit;
  final QuranSearchQuery query;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onHover;

  List<TextSpan> _spans(
    List<HighlightSpan> parts,
    TextStyle base,
    TextStyle match,
  ) => [
    for (final p in parts)
      TextSpan(text: p.text, style: p.isMatch ? match : base),
  ];

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final arabicBase = TextStyle(
      fontFamily: AppFonts.quranText,
      fontSize: 21,
      height: 1.75,
      color: sk.text,
    );
    final latinBase = TextStyle(
      fontFamily: SakinaType.text,
      fontSize: 13,
      height: 1.5,
      color: sk.textMuted,
    );
    final arabic = excerpt(highlightArabic(hit.arabicText, query.arabicTerms));
    final translation = hit.translation == null
        ? null
        : excerpt(highlightLatin(hit.translation!, query.latinTerms), lead: 70);

    return MouseRegion(
      onEnter: (_) => onHover(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: SakinaShape.fade,
          curve: SakinaShape.ease,
          padding: const EdgeInsets.fromLTRB(16, 12, 20, 14),
          decoration: BoxDecoration(
            color: selected ? sk.raised : Colors.transparent,
            border: Border(
              left: BorderSide(
                color: selected ? sk.brass : Colors.transparent,
                width: 4,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    hit.surahEnglishName,
                    style: TextStyle(
                      fontSize: SakinaType.xs,
                      fontWeight: FontWeight.w700,
                      color: sk.brassText,
                    ),
                  ),
                  const SizedBox(width: SakinaShape.space2),
                  Text(
                    '${hit.surahNumber}:${hit.ayahNumber}',
                    style: TextStyle(
                      fontSize: SakinaType.xs,
                      color: sk.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    hit.surahName,
                    textDirection: TextDirection.rtl,
                    style: context.arabicText(13, color: sk.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: SakinaShape.space1),
              Text.rich(
                TextSpan(
                  children: _spans(
                    arabic,
                    arabicBase,
                    arabicBase.copyWith(color: sk.accentText),
                  ),
                ),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (translation != null) ...[
                const SizedBox(height: SakinaShape.space1),
                Text.rich(
                  TextSpan(
                    children: _spans(
                      translation,
                      latinBase,
                      latinBase.copyWith(
                        color: sk.accentText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
