import 'package:flutter/material.dart';

import '../../../core/models/ayah.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../shared/widgets/sakina_glow.dart';
import '../../../shared/widgets/star_specks.dart';

/// A single ayah row: number badge, bookmark toggle, Arabic text, translation.
/// While it is being recited it is marked (brass edge, soft malachite wash);
/// with [onTap] set (recitation loaded) a tap seeks to it.
class AyahTile extends StatelessWidget {
  final Ayah ayah;
  final bool showTranslation;
  final double fontSize;
  final bool isBookmarked;
  final VoidCallback onBookmarkTap;
  final bool isReciting;
  final VoidCallback? onTap;

  const AyahTile({
    super.key,
    required this.ayah,
    required this.showTranslation,
    required this.fontSize,
    required this.isBookmarked,
    required this.onBookmarkTap,
    this.isReciting = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Semantics(
      selected: isReciting,
      child: InkWell(
        onTap: onTap,
        borderRadius: SakinaShape.radius,
        hoverColor: sk.raised.withValues(alpha: 0.5),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: SakinaShape.ease,
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          decoration: BoxDecoration(
            // Night: a malachite wash; manuscript: the lifted paper tone.
            color: isReciting
                ? (sk.isDark
                      ? sk.accentFill.withValues(alpha: 0.22)
                      : sk.raised)
                : sk.raised.withValues(alpha: 0),
            border: Border(
              left: BorderSide(
                color: isReciting ? sk.brass : sk.brass.withValues(alpha: 0),
                width: SakinaShape.ruleStrong,
              ),
            ),
          ),
          child: _content(context),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Ayah number + bookmark row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                _AyahBadge(number: ayah.ayahNumber),
                AnimatedOpacity(
                  opacity: isReciting ? 1 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: Padding(
                    padding: const EdgeInsets.only(left: SakinaShape.space2),
                    child: Icon(
                      Icons.graphic_eq,
                      size: 16,
                      color: context.sk.nowMark,
                      semanticLabel: isReciting ? 'Reciting' : null,
                    ),
                  ),
                ),
              ],
            ),
            IconButton(
              onPressed: onBookmarkTap,
              icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border),
              color: isBookmarked ? context.sk.brassText : context.sk.textMuted,
              iconSize: 16,
              // Compact: a full 48 px target here pushed the Arabic down.
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              padding: EdgeInsets.zero,
              tooltip: isBookmarked ? 'Remove bookmark' : 'Bookmark ayah',
            ),
          ],
        ),
        const SizedBox(height: SakinaShape.space2),

        // Arabic text (right-to-left); glows while recited or reached from
        // search (see SakinaGlowScope in AyahJumpTarget).
        Directionality(
          textDirection: TextDirection.rtl,
          child: SakinaGlowText(
            ayah.arabicText,
            active: isReciting,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: AppFonts.quranText,
              fontSize: fontSize,
              height: 1.9,
              color: context.sk.text,
            ),
          ),
        ),

        // English translation
        if (showTranslation && ayah.translation != null) ...[
          const SizedBox(height: 10),
          Text(
            ayah.translation!,
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: context.sk.textMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }
}

class _AyahBadge extends StatelessWidget {
  final int number;
  const _AyahBadge({required this.number});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: context.sk.brassText.withValues(alpha: 0.12),
        borderRadius: SakinaShape.radius,
        border: Border.all(color: context.sk.brassText.withValues(alpha: 0.25)),
      ),
      child: Text(
        '$number',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: context.sk.brassText,
        ),
      ),
    );
  }
}

/// Shown when a surah's ayahs could not be loaded.
class EmptyAyahsView extends StatelessWidget {
  const EmptyAyahsView({super.key});

  @override
  Widget build(BuildContext context) {
    return StarSpecks(
      seed: 17,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 56,
              color: context.sk.brassText.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 20),
            Text(
              "This surah couldn't be loaded.",
              style: TextStyle(
                color: context.sk.text,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try another surah, or restart the app.',
              style: TextStyle(color: context.sk.textMuted, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
