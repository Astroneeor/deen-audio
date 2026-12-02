import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../reading/providers/reading_providers.dart';
import '../../reading/ui/reading_entry_tile.dart';
import '../../reading/ui/reading_progress_view.dart';
import '../../reading/ui/reading_tracker_scope.dart';
import '../../recitation/providers/recitation_providers.dart';
import '../providers/quran_providers.dart';
import '../providers/quran_search_providers.dart';
import 'ayah_reader.dart';
import 'surah_list.dart';

/// Quran reader screen — two-panel desktop layout.
///
/// ┌─────────────────────┬────────────────────────────────────┐
/// │  SurahList (260px)  │         AyahReader (expanded)      │
/// └─────────────────────┴────────────────────────────────────┘
///
/// On launch the last-read surah is restored automatically. "Your reading"
/// (top of the left panel) swaps the reader for the reading progress view;
/// the reader is wrapped in [ReadingTrackerScope], which records sessions.
class QuranScreen extends ConsumerWidget {
  const QuranScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Open the next surah when the recitation moves on to it.
    ref.watch(recitationFollowProvider);

    // Restore last-read surah on first load.
    ref.listen(lastReadProvider, (_, next) {
      next.whenData((pos) {
        final current = ref.read(selectedSurahNumberProvider);
        if (current == 1 && ref.read(ayahFocusRequestProvider) == null) {
          // Only restore if user hasn't already navigated away from default
          // (or opened an ayah from search).
          ref.read(selectedSurahNumberProvider.notifier).state = pos.surah;
        }
      });
    });

    final showProgress = ref.watch(quranPaneProvider) == QuranPane.progress;

    return Row(
      children: [
        // Left: surah navigator
        SizedBox(
          width: 260,
          child: Container(
            color: context.sk.surface,
            child: Column(
              children: [
                const ReadingEntryTile(),
                Divider(height: 1, color: context.sk.rule),
                const Expanded(child: SurahList()),
              ],
            ),
          ),
        ),

        VerticalDivider(width: 1, color: context.sk.rule),

        // Right: ayah reader, or the reading progress view. The reader stays
        // mounted (offstage, animations paused) to keep its scroll position.
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Offstage(
                offstage: showProgress,
                child: TickerMode(
                  enabled: !showProgress,
                  child: ReadingTrackerScope(
                    active: !showProgress,
                    child: const AyahReader(),
                  ),
                ),
              ),
              if (showProgress) const ReadingProgressView(),
            ],
          ),
        ),
      ],
    );
  }
}
