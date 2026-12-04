import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/utils/byte_formatter.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../data/catalog.dart';
import '../providers/download_providers.dart';
import 'downloads_empty_shelf.dart';
import 'qf_shelf.dart';
import 'pack_card.dart';

/// Downloads screen: the catalog's packs on shelves (Reciters, Adhkar,
/// Hadith, Quran.com) with their progress and actions, and the disk space
/// used in the header. Only what the platform offers is shown: where audio
/// cannot be kept (the web app) there are no Reciters and Adhkar shelves,
/// and a note says that recitation is streamed instead.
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

    final compact = context.isCompact;
    return DefaultTabController(
      length: audio ? 4 : 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Header(),
          if (!audio) const _Note(streamed),
          TabBar(
            // On a phone the tabs keep their width and scroll.
            isScrollable: compact,
            tabAlignment: compact ? TabAlignment.start : null,
            tabs: [
              if (audio) const Tab(text: 'Reciters'),
              if (audio) const Tab(text: 'Adhkar'),
              const Tab(text: 'Hadith'),
              const Tab(text: 'Quran.com'),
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
                  if (audio) ...[
                    _Shelf(packs: _ofKind(c, PackKind.quranReciter)),
                    _Shelf(
                      packs: _ofKind(c, PackKind.adhkarScans),
                      emptyHint:
                          'Adhkar scans will appear here once a source is '
                          'available.',
                    ),
                  ],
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
    final compact = context.isCompact;
    // A phone has the title in its top bar: only the space used is left.
    if (compact && used == null) return const SizedBox.shrink();
    return Padding(
      padding: compact
          ? const EdgeInsets.fromLTRB(16, 12, 16, 4)
          : const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: Row(
        children: [
          if (!compact)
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

/// A quiet line above the shelves (what this platform does instead).
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final side = context.isCompact ? 16.0 : 24.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 4, side, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 16, color: context.sk.brassText),
          const SizedBox(width: SakinaShape.space3),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: context.sk.textMuted, fontSize: 13),
            ),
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
    final side = context.isCompact ? 12.0 : 24.0;
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(side, 16, side, 24),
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
