import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/ayah.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/widgets/sakina_glow.dart';
import '../../../shared/widgets/sakina_label.dart';
import '../../quran/providers/quran_providers.dart';
import '../providers/now_playing_providers.dart';

/// Follow-along on now playing: the recited ayah glowing, with the ayahs
/// either side dimmed. Without follow-along, a quiet note on when it shows.
class FollowAlongPane extends ConsumerWidget {
  const FollowAlongPane({super.key, required this.follow});

  final FollowAlong? follow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final f = follow;
    if (f == null) {
      return Align(
        alignment: Alignment.topRight,
        child: Text(
          'Ayah-by-ayah follow-along appears when this recitation has '
          'timings and its surah is open in the Quran reader.',
          textAlign: TextAlign.right,
          style: TextStyle(fontSize: SakinaType.sm, color: sk.textMuted),
        ),
      );
    }
    final showTranslation = ref.watch(showTranslationProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: SakinaLabel(
            'Ayah ${f.current.ayahNumber} of ${f.total}',
            color: sk.nowMark,
          ),
        ),
        const SizedBox(height: SakinaShape.space3),
        _Neighbour(ayah: f.previous),
        const SizedBox(height: SakinaShape.space2),
        Flexible(
          child: AnimatedSwitcher(
            duration: SakinaShape.settle,
            switchInCurve: SakinaShape.ease,
            switchOutCurve: SakinaShape.ease,
            child: SingleChildScrollView(
              key: ValueKey(f.current.ayahNumber),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SakinaGlowText(
                    f.current.arabicText,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppFonts.quranText,
                      fontSize: 32,
                      height: 1.9,
                      color: sk.text,
                    ),
                  ),
                  if (showTranslation && f.current.translation != null) ...[
                    const SizedBox(height: SakinaShape.space2),
                    Text(
                      f.current.translation!,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: SakinaType.sm,
                        height: 1.5,
                        fontStyle: FontStyle.italic,
                        color: sk.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: SakinaShape.space2),
        _Neighbour(ayah: f.next),
      ],
    );
  }
}

/// A neighbouring ayah: one dimmed line, fading out where it is cut.
class _Neighbour extends StatelessWidget {
  const _Neighbour({required this.ayah});

  final Ayah? ayah;

  @override
  Widget build(BuildContext context) {
    final a = ayah;
    if (a == null) return const SizedBox(height: 40);
    return ExcludeSemantics(
      child: Text(
        a.arabicText,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.fade,
        textAlign: TextAlign.right,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: AppFonts.quranText,
          fontSize: 20,
          height: 2,
          color: context.sk.textMuted.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
