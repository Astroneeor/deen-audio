import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/ayah.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../../recitation/providers/recitation_providers.dart';
import '../providers/quran_providers.dart';
import 'ayah_jump.dart';
import 'ayah_tile.dart';

/// The ayahs of the open surah, marking the one being recited; a tap seeks
/// to an ayah while its recitation is loaded and timed.
class AyahList extends ConsumerWidget {
  final List<Ayah> ayahs;
  final bool showTranslation;
  final double fontSize;
  final ScrollController controller;
  final GlobalKey Function(int ayah) keyFor;
  final void Function(Ayah) onAyahVisible;
  final VoidCallback onUserScroll;
  final void Function(int ayah) onSeek;

  const AyahList({
    super.key,
    required this.ayahs,
    required this.showTranslation,
    required this.fontSize,
    required this.controller,
    required this.keyFor,
    required this.onAyahVisible,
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

    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n is UserScrollNotification) onUserScroll();
        if (n is ScrollUpdateNotification && ayahs.isNotEmpty) {
          // Approximate visible ayah from scroll ratio
          final ratio =
              (controller.offset / (controller.position.maxScrollExtent + 1))
                  .clamp(0.0, 1.0);
          final idx = (ratio * (ayahs.length - 1)).round();
          onAyahVisible(ayahs[idx]);
        }
        return false;
      },
      // AyahJumpScope/Target: search scrolls to and highlights an ayah.
      child: AyahJumpScope(
        ayahs: ayahs,
        controller: controller,
        child: ListView.separated(
          controller: controller,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          itemCount: ayahs.length,
          separatorBuilder: (_, __) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Divider(height: 16, color: context.sk.ruleSoft),
          ),
          itemBuilder: (_, i) {
            final ayah = ayahs[i];
            final n = ayah.ayahNumber;
            return KeyedSubtree(
              key: keyFor(n),
              child: AyahJumpTarget(
                ayah: ayah,
                child: AyahTile(
                  ayah: ayah,
                  showTranslation: showTranslation,
                  fontSize: fontSize,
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
    );
  }
}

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
            child: ShimmerBox(width: 420, height: 30),
          ),
          const SizedBox(height: 12),
          const ShimmerBox(width: 300, height: 14),
          const SizedBox(height: 28),
        ],
      ],
    );
  }
}
