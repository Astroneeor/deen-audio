import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../recitation/providers/recitation_providers.dart';
import '../../recitation/ui/recitation_controls.dart';
import '../providers/quran_providers.dart';

/// Reader header: surah name and details, the ayah being recited, the
/// recitation controls and the translation toggle.
class AyahReaderHeader extends ConsumerWidget {
  const AyahReaderHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedNumber = ref.watch(selectedSurahNumberProvider);
    final showTranslation = ref.watch(showTranslationProvider);
    final surah = ref
        .watch(surahsProvider)
        .valueOrNull
        ?.where((s) => s.number == selectedNumber)
        .firstOrNull;
    final reciting = ref.watch(recitingAyahProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (surah != null) ...[
                  Text(
                    surah.name,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppFonts.quranText,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: context.sk.accentText,
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      text:
                          '${surah.englishName} · '
                          '${surah.englishNameTranslation} · '
                          '${surah.numberOfAyahs} ayahs · '
                          '${surah.revelationType}',
                      children: [
                        if (reciting != null)
                          TextSpan(
                            text: '   Reciting ayah $reciting',
                            style: TextStyle(
                              color: context.sk.nowMark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: context.sk.textMuted),
                  ),
                ] else
                  Text(
                    'Select a surah',
                    style: TextStyle(color: context.sk.textMuted, fontSize: 14),
                  ),
              ],
            ),
          ),
          const SizedBox(width: SakinaShape.space4),
          const RecitationControls(),
          const SizedBox(width: SakinaShape.space2),
          Tooltip(
            message: showTranslation ? 'Hide translation' : 'Show translation',
            child: IconButton(
              onPressed: () => ref
                  .read(showTranslationProvider.notifier)
                  .set(!showTranslation),
              icon: Icon(
                showTranslation ? Icons.translate : Icons.translate_outlined,
              ),
              color: showTranslation
                  ? context.sk.accentText
                  : context.sk.textMuted,
              iconSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
