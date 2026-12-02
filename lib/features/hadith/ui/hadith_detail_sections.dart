import 'package:flutter/material.dart';

import '../../../core/models/hadith.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/sakina_tokens.dart';

/// A small brass section label ("EXPLANATION").
class HadithSectionLabel extends StatelessWidget {
  const HadithSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: SakinaShape.space5,
      bottom: SakinaShape.space2,
    ),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: SakinaType.xs,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: context.sk.brassText,
      ),
    ),
  );
}

/// Arabic hadith text: right-to-left, Amiri Quran, as published.
class HadithArabicText extends StatelessWidget {
  const HadithArabicText(this.text, {super.key, this.size = 22});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: SelectableText(
      text,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontFamily: AppFonts.quranText,
        fontSize: size,
        height: 1.9,
        color: context.sk.text,
      ),
    ),
  );
}

/// English body text, selectable.
class HadithBodyText extends StatelessWidget {
  const HadithBodyText(this.text, {super.key, this.muted = false});

  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) => SelectableText(
    text,
    style: TextStyle(
      fontSize: SakinaType.sm + 1,
      height: 1.65,
      color: muted ? context.sk.textMuted : context.sk.text,
    ),
  );
}

/// The grade and its source: HadeethEnc's grade and takhrij (English and
/// Arabic), or each scholar's grade for the Arabic editions.
class HadithGradeBlock extends StatelessWidget {
  const HadithGradeBlock(this.hadith, {super.key});

  final Hadith hadith;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final rows = <(String, String?, String?)>[
      if (hadith.grade != null || hadith.gradeArabic != null)
        ('Grade', hadith.grade, hadith.gradeArabic),
      for (final g in hadith.grades) (g.scholar, g.grade, null),
      if (hadith.takhrij != null || hadith.takhrijArabic != null)
        ('Takhrij', hadith.takhrij, hadith.takhrijArabic),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: SakinaShape.space5),
      padding: const EdgeInsets.all(SakinaShape.space3),
      decoration: BoxDecoration(
        color: sk.surface,
        borderRadius: SakinaShape.radius,
        border: Border(left: BorderSide(color: sk.brass, width: 2)),
      ),
      child: Column(
        children: [
          for (final (label, en, ar) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 150,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: SakinaType.xs,
                        color: sk.textMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      en ?? '',
                      style: TextStyle(
                        fontSize: SakinaType.sm,
                        fontWeight: FontWeight.w600,
                        color: sk.text,
                      ),
                    ),
                  ),
                  if (ar != null)
                    Flexible(
                      child: Text(
                        ar,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontFamily: AppFonts.quranText,
                          fontSize: SakinaType.md,
                          color: sk.text,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Benefits, one per line, with a brass mark.
class HadithBenefitList extends StatelessWidget {
  const HadithBenefitList(this.lines, {super.key, this.arabic = false});

  final List<String> lines;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: SakinaShape.space2),
            child: Row(
              textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 9, 10, 0),
                  child: Transform.rotate(
                    angle: 0.785,
                    child: Container(width: 5, height: 5, color: sk.brass),
                  ),
                ),
                Expanded(
                  child: arabic
                      ? HadithArabicText(line, size: 18)
                      : HadithBodyText(line),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
