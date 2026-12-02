import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/widgets/sakina_glow.dart';
import '../../recitation/providers/recitation_providers.dart';
import '../../recitation/ui/hifz_controls.dart';
import '../../recitation/ui/recitation_controls.dart';
import '../providers/quran_providers.dart';
import 'qf/quran_resource_menu.dart';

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
                  SakinaGlowText(
                    surah.name,
                    strength: 0.6,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppFonts.quranText,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: context.sk.accentText,
                    ),
                  ),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${surah.englishName} · '
                          '${surah.englishNameTranslation} · '
                          '${surah.numberOfAyahs} ayahs · '
                          '${surah.revelationType}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.sk.textMuted,
                          ),
                        ),
                      ),
                      if (reciting != null) ...[
                        const SizedBox(width: SakinaShape.space3),
                        Icon(
                          Icons.graphic_eq,
                          size: 14,
                          color: context.sk.nowMark,
                        ),
                        const SizedBox(width: SakinaShape.space1),
                        Flexible(
                          child: Text(
                            'Reciting ayah $reciting',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.sk.nowMark,
                            ),
                          ),
                        ),
                      ],
                    ],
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
          const Flexible(child: HifzControls()),
          const SizedBox(width: SakinaShape.space2),
          const RecitationControls(),
          const SizedBox(width: SakinaShape.space2),
          const QuranResourceMenu(),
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
