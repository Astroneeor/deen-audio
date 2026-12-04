import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/utils/byte_formatter.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../data/catalog.dart';
import '../providers/download_providers.dart';
import 'downloads_empty_shelf.dart';
import 'qf_shelf.dart';
import 'pack_card.dart';

/// Downloads screen: the catalog's packs on two shelves (Reciters, Adhkar)
/// with their progress and actions, and the disk space used in the header.
class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    // Large audio is not kept in the web app (it streams recitation from
    // the reader); the small imported packs (hadith) are kept, where the
    // browser is allowed to fetch them.
    final caps = ref.watch(platformCapabilitiesProvider);
    final audio = caps.canDownloadFiles;
    const streamed =
        'Recitation is streamed in the web app: open a surah in the Quran '
        'tab and press play. Keeping it for offline listening needs the '
        'desktop app.';

    return DefaultTabController(
      length: 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Header(),
          TabBar(
            tabs: [
              Tab(text: 'Reciters'),
              Tab(text: 'Adhkar'),
              Tab(text: 'Hadith'),
              Tab(text: 'Quran.com'),
            ],
            indicatorColor: context.sk.accentText,
            labelColor: context.sk.accentText,
            unselectedLabelColor: context.sk.textMuted,
            labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            unselectedLabelStyle: TextStyle(fontSize: 13),
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: context.sk.rule,
          ),
          Expanded(
            child: catalog.when(
              data: (c) => TabBarView(
                children: [
                  _Shelf(
                    packs: audio ? _ofKind(c, PackKind.quranReciter) : const [],
                    emptyHint: audio ? null : streamed,
                  ),
                  _Shelf(
                    packs: audio ? _ofKind(c, PackKind.adhkarScans) : const [],
                    emptyHint:
                        'Adhkar scans will appear here once a source is '
                        'available.',
                  ),
                  _Shelf(
                    packs: [
                      for (final p in _ofKind(c, PackKind.hadithCollection))
                        if (!caps.isWeb || p.fetchableInBrowser) p,
                    ],
                  ),
                  const QfShelf(),
                ],
              ),
              loading: () => const _ShelfSkeleton(),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Could not load the download catalog: $e',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.sk.alertText),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

List<CatalogPack> _ofKind(Catalog c, PackKind kind) =>
    c.packs.where((p) => p.kind == kind).toList();

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final used = ref.watch(downloadsUsedBytesProvider).valueOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Downloads',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.display(26),
            ),
          ),
          if (used != null)
            Text(
              '${formatBytes(used)} used',
              style: TextStyle(color: context.sk.textMuted, fontSize: 12),
            ),
        ],
      ),
    );
  }
}

class _Shelf extends StatelessWidget {
  final List<CatalogPack> packs;
  final String? emptyHint;

  const _Shelf({required this.packs, this.emptyHint});

  @override
  Widget build(BuildContext context) {
    if (packs.isEmpty) return DownloadsEmptyShelf(hint: emptyHint);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      itemCount: packs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => PackCard(pack: packs[i]),
    );
  }
}

class _ShelfSkeleton extends StatelessWidget {
  const _ShelfSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) =>
          const ShimmerBox(width: double.infinity, height: 110),
    );
  }
}
