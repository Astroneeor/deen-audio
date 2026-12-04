import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/hadith.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../providers/hadith_providers.dart';
import 'hadith_detail_sections.dart';

/// One hadith in full: Arabic, English, grade with its source, takhrij,
/// explanation and benefits (Arabic commentary folded away), with a
/// bookmark toggle and a way back to the list.
class HadithDetailView extends ConsumerWidget {
  const HadithDetailView({super.key, required this.hadith});

  final Hadith hadith;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final saved = ref.watch(isHadithBookmarkedProvider(hadith.key));
    final arabicCommentary =
        hadith.explanationArabic != null || hadith.benefitsArabic != null;
    final english = hadith.textEnglish != null;
    final compact = context.isCompact;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            ref.read(hadithBrowserProvider.notifier).closeHadith(),
      },
      child: Focus(
        autofocus: true,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            compact ? SakinaShape.space4 : SakinaShape.space5,
            compact ? SakinaShape.space1 : SakinaShape.space3,
            compact ? SakinaShape.space2 : SakinaShape.space5,
            SakinaShape.space6,
          ),
          children: [
            Row(
              children: [
                // A phone has back in its top bar.
                if (!compact)
                  TextButton.icon(
                    onPressed: () =>
                        ref.read(hadithBrowserProvider.notifier).closeHadith(),
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('Back to list'),
                  ),
                if (!compact) const Spacer(),
                Text(
                  'No. ${hadith.number}',
                  style: TextStyle(
                    fontSize: SakinaType.xs,
                    color: sk.textMuted,
                  ),
                ),
                if (compact)
                  const Spacer()
                else
                  const SizedBox(width: SakinaShape.space2),
                if (hadith.link != null)
                  IconButton(
                    tooltip: 'Copy link to the source',
                    icon: const Icon(Icons.link, size: 18),
                    color: sk.textMuted,
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: hadith.link!)),
                  ),
                IconButton(
                  tooltip: saved ? 'Remove bookmark' : 'Bookmark hadith',
                  icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
                  iconSize: 20,
                  color: saved ? sk.brassText : sk.textMuted,
                  onPressed: () => ref
                      .read(hadithBookmarkRepositoryProvider)
                      .toggle(hadith.key),
                ),
              ],
            ),
            if (hadith.title != null) ...[
              const SizedBox(height: SakinaShape.space2),
              Text(hadith.title!, style: context.display(SakinaType.lg)),
            ],
            if (hadith.textArabic != null) ...[
              const SizedBox(height: SakinaShape.space4),
              HadithArabicText(hadith.textArabic!),
            ],
            if (english) ...[
              const SizedBox(height: SakinaShape.space4),
              HadithBodyText(hadith.textEnglish!),
            ],
            HadithGradeBlock(hadith),
            if (hadith.explanation != null) ...[
              const HadithSectionLabel('Explanation'),
              HadithBodyText(hadith.explanation!),
            ],
            if (hadith.benefitLines.isNotEmpty) ...[
              const HadithSectionLabel('Benefits'),
              HadithBenefitList(hadith.benefitLines),
            ],
            if (arabicCommentary) _ArabicCommentary(hadith, open: !english),
          ],
        ),
      ),
    );
  }
}

/// HadeethEnc's Arabic explanation and benefits; folded when English is
/// shown, open for Arabic-only hadith.
class _ArabicCommentary extends StatelessWidget {
  const _ArabicCommentary(this.hadith, {required this.open});

  final Hadith hadith;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Padding(
      padding: const EdgeInsets.only(top: SakinaShape.space4),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: open,
          tilePadding: EdgeInsets.zero,
          iconColor: sk.brassText,
          collapsedIconColor: sk.textMuted,
          title: Text(
            'الشرح والفوائد · Arabic explanation and benefits',
            style: TextStyle(fontSize: SakinaType.sm, color: sk.text),
          ),
          children: [
            if (hadith.explanationArabic != null)
              HadithArabicText(hadith.explanationArabic!, size: 18),
            if (hadith.benefitLinesArabic.isNotEmpty) ...[
              const SizedBox(height: SakinaShape.space3),
              HadithBenefitList(hadith.benefitLinesArabic, arabic: true),
            ],
          ],
        ),
      ),
    );
  }
}
