import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/widgets/compact/compact_bar_override.dart';
import '../../../shared/widgets/compact/compact_top_bar.dart';
import '../../reading/providers/reading_providers.dart';
import '../providers/quran_providers.dart';

/// The compact (phone) top bar of the Quran tab, by pane: "Quran" over the
/// surah list; over the reader the open surah's name (never cut short: the
/// bar wraps it), back to the list and the translation toggle; over "Your
/// reading" and "Bookmarks" their name and back. Nothing in a desktop
/// window, which has no top bar.
class QuranCompactBar extends ConsumerStatefulWidget {
  const QuranCompactBar({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<QuranCompactBar> createState() => _QuranCompactBarState();
}

class _QuranCompactBarState extends ConsumerState<QuranCompactBar> {
  // The bar is set again only when the spec is a new object.
  (QuranPane, String, bool)? _for;
  CompactBarSpec _spec = const CompactBarSpec(title: 'Quran');

  @override
  Widget build(BuildContext context) {
    final pane = ref.watch(quranPaneProvider);
    final number = ref.watch(selectedSurahNumberProvider);
    final translated = ref.watch(showTranslationProvider);
    final surah = ref
        .watch(surahsProvider)
        .valueOrNull
        ?.where((s) => s.number == number)
        .firstOrNull;
    final title = switch (pane) {
      QuranPane.list => 'Quran',
      QuranPane.reader => surah?.englishName ?? 'Surah $number',
      QuranPane.progress => 'Your reading',
      QuranPane.bookmarks => 'Bookmarks',
    };
    final key = (pane, title, translated);
    if (key != _for) {
      _for = key;
      final panes = ref.read(quranPaneProvider.notifier);
      _spec = CompactBarSpec(
        title: title,
        onBack: pane == QuranPane.list ? null : panes.showList,
        actions: [
          if (pane == QuranPane.reader)
            CompactIconButton(
              tooltip: translated ? 'Hide translation' : 'Show translation',
              icon: translated ? Icons.translate : Icons.translate_outlined,
              color: translated ? context.sk.accentText : null,
              onPressed: () =>
                  ref.read(showTranslationProvider.notifier).set(!translated),
            ),
        ],
      );
    }
    return CompactTopBarOverride(
      route: AppRoutes.quran,
      spec: _spec,
      child: widget.child,
    );
  }
}
