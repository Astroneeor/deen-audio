import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/route_mirror.dart';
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
import 'quran_compact_bar.dart';
import 'surah_list.dart';

/// Quran reader screen. In a desktop window, two panels:
///
/// ┌─────────────────────┬────────────────────────────────────┐
/// │  SurahList (260px)  │         AyahReader (expanded)      │
/// └─────────────────────┴────────────────────────────────────┘
///
/// In the compact (phone) layout each is a page of its own: the surah list
/// at `/quran`, the reader at `/quran/<surah>`, with back to the list.
///
/// On first show the last-read surah AND ayah are restored (the ayah at the
/// top), unless the user, a search or the URL already chose where to go.
/// "Your reading" and "Bookmarks" (top of the surah list) swap the reader
/// for their pane; the reader is wrapped in [ReadingTrackerScope], which
/// records sessions.
///
/// What shows is [quranPaneProvider] and [selectedSurahNumberProvider]; a
/// [RouteMirror] keeps the URL in step with them (see
/// [QuranPaneController.openRoute] for what each URL opens).
class QuranScreen extends ConsumerStatefulWidget {
  const QuranScreen({super.key});

  @override
  ConsumerState<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends ConsumerState<QuranScreen> {
  bool _restored = false;

  /// A URL named the surah to open: the last-read one is then not wanted.
  bool _routed = false;

  /// Keeps the reader (its scroll position) when the layout changes.
  final _readerKey = GlobalKey(debugLabel: 'quran reader');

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
            !_routed &&
            ref.read(selectedSurahNumberProvider) == 1 &&
            ref.read(ayahFocusRequestProvider) == null;
        if (untouched) {
          ref.read(quranSearchActionsProvider).revealAyah(pos.surah, pos.ayah);
        }
      });
    }, fireImmediately: true);
  }

  String? _openRoute(
    String? page,
    Uri uri, {
    required bool compact,
    required bool entering,
  }) {
    // Switched to the tab: what was open in it stays open.
    if (page == null && entering) return ref.read(quranLocationProvider);
    final exists = ref
        .read(quranPaneProvider.notifier)
        .openRoute(
          page,
          ayah: int.tryParse(uri.queryParameters['ayah'] ?? ''),
          compact: compact,
        );
    // A page that does not exist ends at what the state does show; back
    // from `/quran/2?ayah=255` is plain `/quran`.
    if (!exists) return ref.read(quranLocationProvider);
    if (int.tryParse(page ?? '') != null) _routed = true;
    return page == null && uri.hasQuery ? AppRoutes.quran : null;
  }

  @override
  Widget build(BuildContext context) {
    // Open the next surah when the recitation moves on to it.
    ref.watch(recitationFollowProvider);
    final compact = context.isCompact;
    final pane = ref.watch(quranPaneProvider);
    final showReader =
        pane == QuranPane.reader || (!compact && pane == QuranPane.list);

    // The reader, or another pane over it. The reader stays mounted
    // (offstage, animations paused) to keep its scroll position.
    final panes = Stack(
      fit: StackFit.expand,
      children: [
        KeyedSubtree(
          key: _readerKey,
          child: Offstage(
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
        ),
        if (pane == QuranPane.progress) const ReadingProgressView(),
        if (pane == QuranPane.bookmarks) const BookmarksView(),
        if (compact && pane == QuranPane.list) const _SurahPanel(),
      ],
    );

    return RouteMirror(
      base: AppRoutes.quran,
      location: quranLocationProvider,
      onRoute: _openRoute,
      child: QuranCompactBar(
        child: compact
            ? panes
            : Row(
                children: [
                  const SizedBox(width: 260, child: _SurahPanel()),
                  VerticalDivider(width: 1, color: context.sk.rule),
                  Expanded(child: panes),
                ],
              ),
      ),
    );
  }
}

/// The surah navigator: "Your reading", "Bookmarks" and every surah.
class _SurahPanel extends StatelessWidget {
  const _SurahPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.sk.surface,
      child: Column(
        children: [
          const ReadingEntryTile(),
          const BookmarksEntryTile(),
          Divider(height: 1, color: context.sk.rule),
          const Expanded(child: SurahList()),
        ],
      ),
    );
  }
}
