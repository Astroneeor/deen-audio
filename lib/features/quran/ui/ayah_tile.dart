import 'package:flutter/material.dart';

import '../../../core/models/ayah.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../core/theme/app_fonts.dart';

/// A single ayah row: number badge, bookmark toggle, Arabic text, translation.
class AyahTile extends StatelessWidget {
  final Ayah ayah;
  final bool showTranslation;
  final double fontSize;
  final bool isBookmarked;
  final VoidCallback onBookmarkTap;

  const AyahTile({
    super.key,
    required this.ayah,
    required this.showTranslation,
    required this.fontSize,
    required this.isBookmarked,
    required this.onBookmarkTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Ayah number + bookmark row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _AyahBadge(number: ayah.ayahNumber),
            IconButton(
              onPressed: onBookmarkTap,
              icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border),
              color: isBookmarked ? context.sk.brassText : context.sk.textMuted,
              iconSize: 16,
              splashRadius: 14,
              tooltip: isBookmarked ? 'Remove bookmark' : 'Bookmark ayah',
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Arabic text (right-to-left)
        Directionality(
          textDirection: TextDirection.rtl,
          child: Text(
            ayah.arabicText,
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
    return Center(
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
    );
  }
}
