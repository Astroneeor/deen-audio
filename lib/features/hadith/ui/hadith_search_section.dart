import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/hadith.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../providers/hadith_providers.dart';
import '../providers/hadith_search_providers.dart';
import 'hadith_list_view.dart';

/// The global search panel's second section: hadith matching the same text
/// as the Quran results. Hidden when nothing matches (or none downloaded).
class HadithSearchSection extends ConsumerWidget {
  const HadithSearchSection({super.key, required this.onOpen});

  final ValueChanged<HadithSummary> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hits = ref.watch(globalHadithResultsProvider).valueOrNull;
    if (hits == null || hits.isEmpty) return const SizedBox.shrink();
    final sk = context.sk;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, color: sk.rule),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
          child: Text(
            'HADITH',
            style: TextStyle(
              fontSize: SakinaType.xs,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: sk.brassText,
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 200),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final h in hits)
                HadithListTile(
                  hadith: h,
                  showCollection: true,
                  onTap: () => onOpen(h),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Opens [hadith] on the hadith screen (call before navigating there).
void openHadithFromSearch(WidgetRef ref, HadithSummary hadith) {
  ref.read(hadithShowSavedProvider.notifier).state = false;
  ref.read(hadithSearchTextProvider.notifier).state = '';
  ref.read(hadithBrowserProvider.notifier).openCollection(hadith.collectionId);
  ref.read(hadithBrowserProvider.notifier).openHadith(hadith.key);
}
