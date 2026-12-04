import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/widgets/sakina_glow.dart';
import '../../recitation/providers/recitation_providers.dart';
import '../../recitation/ui/hifz_controls.dart';
import '../../recitation/ui/recitation_controls.dart';
import '../../../shared/layout/compact_layout.dart';
import '../providers/quran_providers.dart';
import 'ayah_reader_header_compact.dart';
import 'qf/quran_resource_menu.dart';

/// Reader header: surah name and details, the ayah being recited, the
/// recitation controls and the translation toggle.
class AyahReaderHeader extends ConsumerWidget {
  const AyahReaderHeader({super.key});

  /// Header width (inside its padding) from which the hifz loop shows in
  /// full beside the reciter picker.
  static const _roomy = 860.0;

  /// Header width below which the recitation controls move to a second
  /// row, leaving the first to the surah name. A 1200 px window (670 here)
  /// keeps the single row.
  static const _stacked = 640.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (context.isCompact) return const AyahReaderHeaderCompact();
    final selectedNumber = ref.watch(selectedSurahNumberProvider);
    final showTranslation = ref.watch(showTranslationProvider);
    final surah = ref
        .watch(surahsProvider)
        .valueOrNull
        ?.where((s) => s.number == selectedNumber)
        .firstOrNull;
    final reciting = ref.watch(recitingAyahProvider);

    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (surah != null) ...[
          SakinaGlowText(
            surah.name,
            strength: 0.6,
            textDirection: TextDirection.rtl,
            // One line whatever the width: it must never wrap per glyph.
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppFonts.quranText,
              fontSize: 22,
              // The face's own line height: room for the tails that hang
              // under the line, which the theme's tighter one cut into.
              height: kTextHeightNone,
              fontWeight: FontWeight.w700,
              color: context.sk.accentText,
            ),
          ),
          _SurahLine(
            name: surah.englishName,
            details:
                '${surah.englishNameTranslation} · '
                '${surah.numberOfAyahs} ayahs · '
                '${surah.revelationType}',
            reciting: reciting,
          ),
        ] else
          Text(
            'Select a surah',
            style: TextStyle(color: context.sk.textMuted, fontSize: 14),
          ),
      ],
    );
    final text = [
      const QuranResourceMenu(),
      Tooltip(
        message: showTranslation ? 'Hide translation' : 'Show translation',
        child: IconButton(
          onPressed: () =>
              ref.read(showTranslationProvider.notifier).set(!showTranslation),
          icon: Icon(
            showTranslation ? Icons.translate : Icons.translate_outlined,
          ),
          color: showTranslation ? context.sk.accentText : context.sk.textMuted,
          iconSize: 18,
        ),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < _stacked) {
            // Too narrow for one row: the recitation controls get their own
            // line (scaled down rather than cut off if even that is short).
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(child: title),
                    ...text,
                  ],
                ),
                const SizedBox(height: SakinaShape.space2),
                const Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        HifzControls(compact: true),
                        SizedBox(width: SakinaShape.space2),
                        RecitationControls(),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: title),
              const SizedBox(width: SakinaShape.space4),
              // Below [_roomy] the running hifz loop collapses to an icon
              // (and takes no flex share), so the surah name keeps its room
              // at 1200 px windows and smaller.
              if (box.maxWidth < _roomy)
                const HifzControls(compact: true)
              else
                const Flexible(child: HifzControls()),
              const SizedBox(width: SakinaShape.space2),
              const RecitationControls(),
              const SizedBox(width: SakinaShape.space2),
              ...text,
            ],
          );
        },
      ),
    );
  }
}

/// "Al-Faatiha · The Opening · 7 ayahs · Meccan" and, while reciting,
/// "Reciting ayah 3". The details give way first, then the reciting label
/// (dropped once there is no room for a readable part of it); the name is
/// cut short only when the line is narrower than the name itself.
class _SurahLine extends StatelessWidget {
  const _SurahLine({
    required this.name,
    required this.details,
    required this.reciting,
  });

  final String name, details;
  final int? reciting;

  /// The least room worth giving the reciting label.
  static const _minReciting = 48.0;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final nameStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: sk.textMuted,
    );
    final recitingStyle = nameStyle.copyWith(color: sk.nowMark);
    final label = reciting == null ? null : 'Reciting ayah $reciting';
    double width(String text, TextStyle style) {
      final painter = TextPainter(
        // Measured as the Text below lays it out (inherited family etc.).
        text: TextSpan(
          text: text,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final w = painter.width.ceilToDouble();
      painter.dispose();
      return w;
    }

    return LayoutBuilder(
      builder: (context, box) {
        const recitingGap = SakinaShape.space3 + 14 + SakinaShape.space1;
        final nameWidth = width(name, nameStyle);
        final showLabel =
            label != null &&
            box.maxWidth - nameWidth >= recitingGap + _minReciting;
        final taken =
            nameWidth +
            (showLabel ? recitingGap + width(label, recitingStyle) : 0);
        return Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: nameStyle,
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: math.max(0, box.maxWidth - taken),
              ),
              child: Text(
                ' · $details',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: sk.textMuted),
              ),
            ),
            if (showLabel) ...[
              const SizedBox(width: SakinaShape.space3),
              Icon(Icons.graphic_eq, size: 14, color: sk.nowMark),
              const SizedBox(width: SakinaShape.space1),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: recitingStyle,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
