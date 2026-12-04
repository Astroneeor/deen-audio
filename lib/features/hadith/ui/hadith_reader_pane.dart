import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/models/hadith.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../providers/hadith_providers.dart';
import '../providers/hadith_search_providers.dart';
import 'hadith_detail_view.dart';
import 'hadith_list_view.dart';

/// Right pane: the open hadith; otherwise search results, saved hadith or
/// the browse position's list; otherwise a hint.
class HadithReaderPane extends ConsumerWidget {
  const HadithReaderPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browser = ref.read(hadithBrowserProvider.notifier);
    void open(HadithSummary h) => browser.openHadith(h.key);

    if (ref.watch(selectedHadithKeyProvider) != null) {
      return ref
          .watch(selectedHadithProvider)
          .when(
            data: (h) => h == null
                ? const HadithHint(
                    icon: Icons.search_off,
                    text: 'This hadith is no longer downloaded.',
                  )
                : HadithDetailView(key: ValueKey(h.key), hadith: h),
            loading: () => const HadithListSkeleton(),
            error: (e, _) => HadithHint(icon: Icons.error_outline, text: '$e'),
          );
    }

    if (!ref.watch(hadithSearchQueryProvider).isEmpty) {
      final results = ref.watch(hadithSearchResultsProvider).valueOrNull;
      if (results == null) return const HadithListSkeleton();
      if (results.isEmpty) {
        return const HadithHint(
          icon: Icons.search_off,
          text: 'No hadith match this search.',
        );
      }
      return HadithListView(
        hadiths: results,
        onOpen: open,
        showCollection: true,
      );
    }

    if (ref.watch(hadithShowSavedProvider)) {
      final saved = ref.watch(hadithBookmarksProvider).valueOrNull;
      if (saved == null) return const HadithListSkeleton();
      if (saved.isEmpty) {
        return const HadithHint(
          icon: Icons.bookmark_border,
          text: 'Bookmark a hadith to find it here.',
        );
      }
      return HadithListView(hadiths: saved, onOpen: open, showCollection: true);
    }

    final collections = ref.watch(hadithCollectionsProvider).valueOrNull;
    if (collections == null) return const HadithListSkeleton();
    if (collections.isEmpty) return const _NoCollections();
    if (ref.watch(hadithBrowserProvider).collectionId == null) {
      return const HadithHint(
        icon: Icons.menu_book_outlined,
        text: 'Choose a collection to browse its categories.',
      );
    }
    return ref
        .watch(hadithListProvider)
        .when(
          data: (list) => list.isEmpty
              ? HadithHint(
                  icon: Icons.account_tree_outlined,
                  // A phone only gets here from a category with nothing.
                  text: context.isCompact
                      ? 'No hadith in this category.'
                      : 'Choose a category on the left.',
                )
              : HadithListView(hadiths: list, onOpen: open),
          loading: () => const HadithListSkeleton(),
          error: (e, _) => HadithHint(icon: Icons.error_outline, text: '$e'),
        );
  }
}

/// A quiet centred hint with an icon.
class HadithHint extends StatelessWidget {
  const HadithHint({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(SakinaShape.space5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 40,
            color: context.sk.brassText.withValues(alpha: 0.5),
          ),
          const SizedBox(height: SakinaShape.space3),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.sk.textMuted),
          ),
        ],
      ),
    ),
  );
}

class _NoCollections extends ConsumerWidget {
  const _NoCollections();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
    child: Padding(
      padding: const EdgeInsets.all(SakinaShape.space5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_stories_outlined,
            size: 48,
            color: context.sk.brassText.withValues(alpha: 0.5),
          ),
          const SizedBox(height: SakinaShape.space3),
          Text(
            'No hadith collections yet',
            style: context.display(SakinaType.lg),
          ),
          const SizedBox(height: SakinaShape.space2),
          Text(
            // HadeethEnc's file cannot be fetched by a browser.
            ref.watch(platformCapabilitiesProvider).isWeb
                ? 'Download an Arabic collection to read offline.'
                : 'Download HadeethEnc.com\'s encyclopedia (Arabic and '
                      'English, with explanations) or an Arabic collection '
                      'to read offline.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.sk.textMuted),
          ),
          const SizedBox(height: SakinaShape.space4),
          ElevatedButton.icon(
            onPressed: () => context.go(AppRoutes.downloads),
            icon: const Icon(Icons.download_outlined, size: 18),
            label: const Text('Open Downloads'),
          ),
        ],
      ),
    ),
  );
}
