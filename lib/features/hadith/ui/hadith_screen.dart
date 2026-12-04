import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/arabic_search_text.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../downloads/providers/content_providers.dart';
import '../providers/hadith_providers.dart';
import '../providers/hadith_search_providers.dart';
import 'hadith_browse_panel.dart';
import 'hadith_credit_bar.dart';
import 'hadith_reader_pane.dart';

/// Hadith screen: header (search, saved), collections and categories on the
/// left, the list or the open hadith on the right, the source credit below.
class HadithScreen extends ConsumerWidget {
  const HadithScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(hadithBrowserProvider);
    final installed = ref.watch(installedPacksProvider).valueOrNull ?? const [];
    final shown = [
      for (final p in installed)
        if (p.kind == 'hadithCollection' &&
            (place.collectionId == null || p.id == place.collectionId))
          p,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Header(),
        Divider(height: 1, color: context.sk.rule),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(width: 280, child: HadithBrowsePanel()),
              VerticalDivider(width: 1, color: context.sk.rule),
              const Expanded(child: HadithReaderPane()),
            ],
          ),
        ),
        HadithCreditBar(packs: shown),
      ],
    );
  }
}

class _Header extends ConsumerStatefulWidget {
  const _Header();

  @override
  ConsumerState<_Header> createState() => _HeaderState();
}

class _HeaderState extends ConsumerState<_Header> {
  late final _field = TextEditingController(
    text: ref.read(hadithSearchTextProvider),
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _search(String text) {
    ref.read(hadithSearchTextProvider.notifier).state = text;
    ref.read(selectedHadithKeyProvider.notifier).state = null;
  }

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final saved = ref.watch(hadithShowSavedProvider);
    final count = ref.watch(hadithBookmarkKeysProvider).valueOrNull?.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 16, 12),
      child: Row(
        children: [
          Text('Hadith', style: context.display(SakinaType.xl)),
          const SizedBox(width: SakinaShape.space5),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: _field,
              builder: (context, value, _) {
                final arabic = containsArabic(value.text);
                return TextField(
                  controller: _field,
                  onChanged: _search,
                  textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
                  style: TextStyle(fontSize: SakinaType.sm, color: sk.text),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search hadith in English or Arabic',
                    prefixIcon: Icon(
                      Icons.search,
                      size: 18,
                      color: sk.textMuted,
                    ),
                    suffixIcon: value.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () {
                              _field.clear();
                              _search('');
                            },
                          ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: SakinaShape.space3),
          FilterChip(
            selected: saved,
            showCheckmark: false,
            avatar: Icon(
              saved ? Icons.bookmark : Icons.bookmark_border,
              size: 16,
              color: saved ? sk.brassText : sk.textMuted,
            ),
            label: Text(
              count == null || count == 0 ? 'Saved' : 'Saved · $count',
            ),
            onSelected: (v) {
              ref.read(hadithShowSavedProvider.notifier).state = v;
              ref.read(selectedHadithKeyProvider.notifier).state = null;
            },
          ),
        ],
      ),
    );
  }
}
