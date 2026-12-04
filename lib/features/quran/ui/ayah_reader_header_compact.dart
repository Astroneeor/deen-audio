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

/// The reader header of the compact (phone) layout. The surah's English
/// name, back and the translation toggle are in the top bar (see
/// `QuranCompactBar`); here are its Arabic name in full, its details (which
/// wrap rather than cut), the ayah being recited, and one row of controls:
/// reciter, play, repeat for memorising, translation and word-by-word.
class AyahReaderHeaderCompact extends ConsumerWidget {
  const AyahReaderHeaderCompact({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final number = ref.watch(selectedSurahNumberProvider);
    final surah = ref
        .watch(surahsProvider)
        .valueOrNull
        ?.where((s) => s.number == number)
        .firstOrNull;
    final reciting = ref.watch(recitingAyahProvider);
    final muted = TextStyle(fontSize: SakinaType.xs, color: sk.textMuted);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SakinaShape.space4,
        SakinaShape.space2,
        SakinaShape.space2,
        SakinaShape.space2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (surah != null)
            Padding(
              padding: const EdgeInsets.only(right: SakinaShape.space2),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${surah.englishNameTranslation} · '
                          '${surah.numberOfAyahs} ayahs · '
                          '${surah.revelationType}',
                          style: muted,
                        ),
                        if (reciting != null)
                          Text.rich(
                            TextSpan(
                              children: [
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                      right: SakinaShape.space1,
                                    ),
                                    child: Icon(
                                      Icons.graphic_eq,
                                      size: 14,
                                      color: sk.nowMark,
                                    ),
                                  ),
                                ),
                                TextSpan(text: 'Reciting ayah $reciting'),
                              ],
                            ),
                            style: muted.copyWith(
                              color: sk.nowMark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: SakinaShape.space3),
                  // The whole name: nothing beside it competes for its room.
                  SakinaGlowText(
                    surah.name,
                    strength: 0.6,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppFonts.quranText,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: sk.accentText,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: SakinaShape.space1),
          const Row(
            children: [
              Expanded(child: RecitationControls(touch: true)),
              SizedBox(width: SakinaShape.space1),
              HifzControls(compact: true, touch: true),
              QuranResourceMenu(),
            ],
          ),
        ],
      ),
    );
  }
}
