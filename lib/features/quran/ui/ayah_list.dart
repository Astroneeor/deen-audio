import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/ayah.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../../recitation/providers/recitation_providers.dart';
import '../providers/quran_providers.dart';
import 'ayah_jump.dart';
import 'ayah_menu.dart';
import 'ayah_registry.dart';
import 'ayah_tile.dart';

/// The ayahs of the open surah, marking the one being recited; a tap seeks
/// to an ayah while its recitation is loaded and timed. Each ayah registers
/// in [registry]; [onScrolled] fires whenever what is on screen may have
/// changed (scrolling, or the list's size), for the reader to measure it.
class AyahList extends ConsumerWidget {
  final List<Ayah> ayahs;
  final bool showTranslation;
  final double fontSize;
  final ScrollController controller;
  final AyahRegistry registry;
  final VoidCallback onScrolled;
  final VoidCallback onUserScroll;
  final void Function(int ayah) onSeek;

  const AyahList({
    super.key,
    required this.ayahs,
    required this.showTranslation,
    required this.fontSize,
    required this.controller,
    required this.registry,
    required this.onScrolled,
    required this.onUserScroll,
    required this.onSeek,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarked = ref.watch(bookmarkedAyahsProvider).valueOrNull ?? {};
    final reciting = ref.watch(recitingAyahProvider);
    // Seeking needs the recitation loaded and timed; it is then also marked.
    final canSeek =
        ref.watch(recitationPlaybackProvider).loaded &&
        ref.watch(surahTimingsProvider).valueOrNull != null;

    final compact = context.isCompact;

    bool onMetrics(ScrollMetricsNotification n) {
      if (n.depth == 0) onScrolled();
      return false;
    }

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: onMetrics,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.depth != 0) return false;
          if (n is UserScrollNotification) onUserScroll();
          if (n is ScrollUpdateNotification || n is ScrollEndNotification) {
            onScrolled();
          }
          return false;
        },
        // AyahJumpScope/Target: search scrolls to and highlights an ayah.
        child: AyahJumpScope(
          ayahs: ayahs,
          controller: controller,
          registry: registry,
          child: ListView.separated(
            controller: controller,
            padding: compact
                ? const EdgeInsets.symmetric(horizontal: 8, vertical: 12)
                : const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
            itemCount: ayahs.length,
            separatorBuilder: (_, __) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Divider(height: 16, color: context.sk.ruleSoft),
            ),
            itemBuilder: (_, i) {
              final ayah = ayahs[i];
              final n = ayah.ayahNumber;
              return AyahJumpTarget(
                key: ValueKey(n),
                ayah: ayah,
                child: AyahContextMenu(
                  ayah: ayah,
                  isBookmarked: bookmarked.contains(n),
                  onPlayFrom: canSeek ? () => onSeek(n) : null,
                  child: AyahTile(
                    ayah: ayah,
                    showTranslation: showTranslation,
                    fontSize: compact && fontSize < minPhoneArabic
                        ? minPhoneArabic
                        : fontSize,
                    isBookmarked: bookmarked.contains(n),
                    isReciting: reciting == n,
                    onTap: canSeek ? () => onSeek(n) : null,
                    onBookmarkTap: () => ref
                        .read(quranRepositoryProvider)
                        .toggleBookmark(ayah.surahNumber, n),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The least size of the Quran's Arabic on a phone, whatever the setting.
const double minPhoneArabic = 24;

/// Shimmer placeholder while a surah's ayahs load.
class AyahListSkeleton extends StatelessWidget {
  const AyahListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (var i = 0; i < 4; i++) ...[
          const Align(
            alignment: Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.8,
              child: ShimmerBox(width: double.infinity, height: 30),
            ),
          ),
          const SizedBox(height: 12),
          const Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.6,
              child: ShimmerBox(width: double.infinity, height: 14),
            ),
          ),
          const SizedBox(height: 28),
        ],
      ],
    );
  }
}
