import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../core/text/arabic_search_text.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/compact/compact_bar_override.dart';
import '../../../shared/widgets/route_mirror.dart';
import '../../downloads/providers/content_providers.dart';
import '../providers/hadith_providers.dart';
import '../providers/hadith_search_providers.dart';
import 'hadith_browse_panel.dart';
import 'hadith_compact_body.dart';
import 'hadith_credit_bar.dart';
import 'hadith_reader_pane.dart';

/// Hadith screen: header (search, saved), collections and categories on the
/// left, the list or the open hadith on the right, the source credit below.
///
/// In the compact (phone) layout these are pages, one at a time (see
/// [HadithCompactBody]), and the top bar's back button goes one step back.
/// Every step in (a collection, a category, a hadith) is a step in the URL
/// too (`/hadith/<how deep>`), so browser back and the system back gesture
/// do the same.
class HadithScreen extends ConsumerWidget {
  const HadithScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(hadithBrowserProvider);
    final browser = ref.read(hadithBrowserProvider.notifier);
    final installed = ref.watch(installedPacksProvider).valueOrNull ?? const [];
    final shown = [
      for (final p in installed)
        if (p.kind == 'hadithCollection' &&
            (place.collectionId == null || p.id == place.collectionId))
          p,
    ];
    final compact = context.isCompact;
    final depth = ref.watch(hadithDepthProvider);
    final reading = ref.watch(selectedHadithKeyProvider) != null;
    // Where the browser is, for the phone's top bar.
    final title =
        place.path.lastOrNull?.title ??
        ref
            .watch(hadithCollectionsProvider)
            .valueOrNull
            ?.where((c) => c.id == place.collectionId)
            .firstOrNull
            ?.title ??
        'Hadith';

    return RouteMirror(
      base: AppRoutes.hadith,
      location: hadithLocationProvider,
      onRoute: (page, uri, {required compact, required entering}) {
        if (page == null) {
          // Switched to the tab: what was open in it stays open. A desktop
          // window keeps its place whenever the tab itself is chosen.
          if (entering) return ref.read(hadithLocationProvider);
          if (!compact) return null;
          // The system back gesture pops to the tab's own path, whatever
          // the depth was: it means one step out, as the back button does.
          browser.up();
          return ref.read(hadithLocationProvider);
        }
        browser.upTo(int.tryParse(page) ?? 0);
        // A URL cannot say what to open: deeper than the state is, it
        // falls back to where the state is.
        return ref.read(hadithLocationProvider);
      },
      child: CompactTopBarOverride(
        route: AppRoutes.hadith,
        spec: CompactBarSpec(
          id: (depth, title),
          title: title,
          onBack: depth > 0 ? browser.up : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // An open hadith has the whole page on a phone.
            if (!(compact && reading)) ...[
              const _Header(),
              Divider(height: 1, color: context.sk.rule),
            ],
            Expanded(
              child: compact
                  ? const HadithCompactBody()
                  : Row(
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
        ),
      ),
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
    final compact = context.isCompact;
    final saved = ref.watch(hadithShowSavedProvider);
    final count = ref.watch(hadithBookmarkKeysProvider).valueOrNull?.length;
    return Padding(
      padding: compact
          ? const EdgeInsets.fromLTRB(12, 8, 12, 8)
          : const EdgeInsets.fromLTRB(24, 16, 16, 12),
      child: Row(
        children: [
          // A phone has the title in its top bar.
          if (!compact) ...[
            Text('Hadith', style: context.display(SakinaType.xl)),
            const SizedBox(width: SakinaShape.space5),
          ],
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
                    hintText: compact
                        ? 'Search hadith'
                        : 'Search hadith in English or Arabic',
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
