import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../../reading/providers/reading_providers.dart';
import '../../../shared/widgets/context_menu.dart';
import '../providers/quran_providers.dart';
import 'surah_menu.dart';

/// Left panel: scrollable list of all 114 surahs.
/// Tap to select a surah and update [selectedSurahNumberProvider]; right-
/// click (or long-press, or Shift+F10) for its menu. Rows are a fixed
/// [surahTileHeight] tall so the list lays out by arithmetic.
class SurahList extends ConsumerWidget {
  const SurahList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surahsAsync = ref.watch(surahsProvider);
    final selectedNumber = ref.watch(selectedSurahNumberProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header (the phone's top bar already names the page)
        if (!context.isCompact) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Text('Surahs', style: context.display(18)),
          ),
          Divider(height: 1, color: context.sk.rule),
        ],

        // List
        Expanded(
          child: surahsAsync.when(
            data: (surahs) => ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: surahs.length,
              itemExtent: surahTileHeight,
              itemBuilder: (context, i) {
                final s = surahs[i];
                final isSelected = s.number == selectedNumber;
                void open() {
                  ref.read(selectedSurahNumberProvider.notifier).state =
                      s.number;
                  ref.read(quranPaneProvider.notifier).showReader();
                  // Remember the surah even if the user never scrolls it.
                  ref.read(quranRepositoryProvider).saveLastRead(s.number, 1);
                }

                return ContextMenuRegion(
                  key: ValueKey(s.number),
                  actions: () =>
                      surahMenuActions(context, ref, s, onOpen: open),
                  child: _SurahTile(
                    number: s.number,
                    arabicName: s.name,
                    englishName: s.englishName,
                    ayahCount: s.numberOfAyahs,
                    isSelected: isSelected,
                    onTap: open,
                  ),
                );
              },
            ),
            loading: () => const _SurahListSkeleton(),
            error: (e, _) => Center(
              child: Text(
                'Error: $e',
                style: TextStyle(color: context.sk.alertText),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Height of one surah row (the list's `itemExtent`).
const double surahTileHeight = 60;

// ── Loading skeleton ──────────────────────────────────────────────────────────

class _SurahListSkeleton extends StatelessWidget {
  const _SurahListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: 12,
      itemBuilder: (_, __) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            ShimmerBox(width: 28, height: 12),
            SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShimmerBox(width: 90, height: 14),
                  SizedBox(height: 5),
                  ShimmerBox(width: 120, height: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Surah tile ─────────────────────────────────────────────────────────────────

class _SurahTile extends StatelessWidget {
  final int number;
  final String arabicName;
  final String englishName;
  final int ayahCount;
  final bool isSelected;
  final VoidCallback onTap;

  const _SurahTile({
    required this.number,
    required this.arabicName,
    required this.englishName,
    required this.ayahCount,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? context.sk.brassText.withValues(alpha: 0.08)
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: isSelected
              ? BoxDecoration(
                  border: Border(
                    left: BorderSide(color: context.sk.brassText, width: 3),
                  ),
                )
              : null,
          height: surahTileHeight,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              // Number badge
              SizedBox(
                width: 28,
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? context.sk.brassText
                        : context.sk.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Names
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      arabicName,
                      maxLines: 1,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? context.sk.brassText
                            : context.sk.text,
                        fontFamily: AppFonts.quranText,
                        // The Quran face hangs its tails (ق ر ة) far under
                        // the line: its own line height, not the theme's,
                        // keeps them off the name below.
                        height: kTextHeightNone,
                      ),
                    ),
                    Text(
                      '$englishName · $ayahCount ayahs',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.sk.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
