import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../now_playing/providers/now_playing_providers.dart';
import '../../reading/providers/reading_providers.dart';
import '../../reading/ui/reading_entry_tile.dart';
import '../../reading/ui/reading_progress_view.dart';
import '../../reading/ui/reading_tracker_scope.dart';
import '../../recitation/providers/recitation_providers.dart';
import '../providers/quran_providers.dart';
import '../providers/quran_search_providers.dart';
import 'ayah_reader.dart';
import 'bookmarks_entry_tile.dart';
import 'bookmarks_view.dart';
import 'surah_list.dart';

/// Quran reader screen — two-panel desktop layout.
///
/// ┌─────────────────────┬────────────────────────────────────┐
/// │  SurahList (260px)  │         AyahReader (expanded)      │
/// └─────────────────────┴────────────────────────────────────┘
///
/// On first show the last-read surah AND ayah are restored (the ayah at the
/// top), unless the user or a search already chose where to go. "Your
/// reading" and "Bookmarks" (top of the left panel) swap the reader for
/// their pane; the reader is wrapped in [ReadingTrackerScope], which records
/// sessions.
class QuranScreen extends ConsumerStatefulWidget {
  const QuranScreen({super.key});

  @override
  ConsumerState<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends ConsumerState<QuranScreen> {
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    // The value may already be loaded (Home reads it), so fire at once.
    ref.listenManual(lastReadProvider, (_, next) {
      final pos = next.valueOrNull;
      if (pos == null || _restored) return;
      _restored = true;
      // Providers cannot change while widgets build: restore after it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final untouched =
            ref.read(selectedSurahNumberProvider) == 1 &&
            ref.read(ayahFocusRequestProvider) == null;
        if (untouched) {
          ref.read(quranSearchActionsProvider).revealAyah(pos.surah, pos.ayah);
        }
      });
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    // Open the next surah when the recitation moves on to it.
    ref.watch(recitationFollowProvider);
    final pane = ref.watch(quranPaneProvider);
    final showReader = pane == QuranPane.reader;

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
                const BookmarksEntryTile(),
                Divider(height: 1, color: context.sk.rule),
                const Expanded(child: SurahList()),
              ],
            ),
          ),
        ),

        VerticalDivider(width: 1, color: context.sk.rule),

        // Right: ayah reader, or another pane. The reader stays mounted
        // (offstage, animations paused) to keep its scroll position.
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Offstage(
                offstage: !showReader,
                child: TickerMode(
                  enabled: showReader,
                  child: ReadingTrackerScope(
                    // Not read while now playing covers it.
                    active: showReader && !ref.watch(nowPlayingOpenProvider),
                    child: const AyahReader(),
                  ),
                ),
              ),
              if (pane == QuranPane.progress) const ReadingProgressView(),
              if (pane == QuranPane.bookmarks) const BookmarksView(),
            ],
          ),
        ),
      ],
    );
  }
}
