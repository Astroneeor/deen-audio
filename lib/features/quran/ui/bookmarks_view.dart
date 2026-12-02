import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../../reading/providers/reading_providers.dart';
import '../providers/bookmark_providers.dart';
import '../providers/quran_providers.dart';
import '../providers/quran_search_providers.dart';

/// The Quran screen's Bookmarks pane: every saved ayah in Quran order.
/// Clicking one opens it in the reader, highlighted.
class BookmarksView extends ConsumerWidget {
  const BookmarksView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(bookmarkEntriesProvider);
    final sk = context.sk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 24, 32, 16),
          child: Text('Bookmarks', style: context.display(SakinaType.xl)),
        ),
        Divider(height: 1, color: sk.rule),
        Expanded(
          child: entries.when(
            skipLoadingOnReload: true,
            data: (list) => list.isEmpty
                ? const _Empty()
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _BookmarkRow(
                      key: ValueKey(
                        '${list[i].bookmark.surahNumber}:'
                        '${list[i].bookmark.ayahNumber}',
                      ),
                      entry: list[i],
                    ),
                  ),
            loading: () => const _Skeleton(),
            error: (e, _) => Center(
              child: Text('$e', style: TextStyle(color: sk.alertText)),
            ),
          ),
        ),
      ],
    );
  }
}

class _BookmarkRow extends ConsumerWidget {
  const _BookmarkRow({super.key, required this.entry});

  final BookmarkEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final b = entry.bookmark;
    final name = entry.surah?.englishName ?? 'Surah ${b.surahNumber}';
    void open() {
      ref
          .read(quranSearchActionsProvider)
          .openAyah(b.surahNumber, b.ayahNumber);
      ref.read(quranPaneProvider.notifier).showReader();
    }

    return InkWell(
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 12, 20, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 150,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      color: sk.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Ayah ${b.ayahNumber}',
                    style: TextStyle(color: sk.brassText, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: SakinaShape.space4),
            Expanded(
              child: Text(
                entry.ayah?.arabicText ?? '',
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppFonts.quranText,
                  fontSize: 22,
                  height: 1.8,
                  color: sk.text,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Remove bookmark',
              icon: const Icon(Icons.bookmark, size: 18),
              color: sk.brassText,
              onPressed: () => ref
                  .read(quranRepositoryProvider)
                  .toggleBookmark(b.surahNumber, b.ayahNumber),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bookmark_border, size: 40, color: context.sk.brass),
          const SizedBox(height: SakinaShape.space4),
          Text('No bookmarks yet', style: context.display(20)),
          const SizedBox(height: SakinaShape.space2),
          Text(
            'Use the bookmark beside any ayah to keep your place.',
            style: TextStyle(color: context.sk.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(32, 16, 32, 16),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (var i = 0; i < 5; i++) ...[
          const Row(
            children: [
              ShimmerBox(width: 120, height: 14),
              Spacer(),
              ShimmerBox(width: 320, height: 24),
            ],
          ),
          const SizedBox(height: 28),
        ],
      ],
    );
  }
}
