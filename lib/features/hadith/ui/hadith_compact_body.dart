import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/hadith.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../providers/hadith_providers.dart';
import '../providers/hadith_search_providers.dart';
import 'hadith_browse_panel.dart';
import 'hadith_list_view.dart';
import 'hadith_reader_pane.dart';

/// The hadith screen's content in the compact (phone) layout: one page at
/// a time where a desktop window shows the browse panel beside the reader.
///
/// The open hadith; else search results or saved hadith; else the browse
/// position: the collections, then a collection's categories, and under a
/// category its subcategories followed by its own hadith (or only those,
/// where it has no subcategories).
class HadithCompactBody extends ConsumerWidget {
  const HadithCompactBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(hadithBrowserProvider);
    final reading =
        ref.watch(selectedHadithKeyProvider) != null ||
        !ref.watch(hadithSearchQueryProvider).isEmpty ||
        ref.watch(hadithShowSavedProvider);
    final collections = ref.watch(hadithCollectionsProvider).valueOrNull;
    // The reader pane also has the hints for "nothing downloaded yet".
    if (reading || collections == null || collections.isEmpty) {
      return const HadithReaderPane();
    }
    if (place.collectionId == null) return const HadithBrowsePanel();

    final categories = ref.watch(hadithCategoriesProvider).valueOrNull;
    if (categories == null) return const HadithListSkeleton();
    if (categories.isEmpty) return const HadithReaderPane();
    final own =
        ref.watch(hadithListProvider).valueOrNull ?? const <HadithSummary>[];
    final browser = ref.read(hadithBrowserProvider.notifier);
    // Subcategories, then (under a label) this category's own hadith.
    final labelAt = own.isEmpty ? -1 : categories.length;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: SakinaShape.space2),
      itemCount: categories.length + (own.isEmpty ? 0 : own.length + 1),
      itemBuilder: (context, i) {
        if (i < categories.length) {
          final c = categories[i];
          return HadithPanelRow(
            title: c.title,
            trailing: c.hadithCount > 0 ? '${c.hadithCount}' : null,
            chevron: c.hasChildren,
            onTap: () => browser.openCategory(c),
          );
        }
        if (i == labelAt) return const HadithPanelLabel('Hadith here');
        final h = own[i - labelAt - 1];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: SakinaShape.space3),
          child: HadithListTile(
            hadith: h,
            onTap: () => browser.openHadith(h.key),
          ),
        );
      },
    );
  }
}
