import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quran/providers/quran_providers.dart';
import '../data/reading_session_tracker.dart';
import '../data/visible_ayahs.dart';
import '../providers/reading_providers.dart';

/// Wraps the ayah reader and reports to the [ReadingSessionTracker] which
/// ayahs are on screen, using the reader's own scroll notifications (so the
/// reader itself needs no tracking code).
///
/// The reader counts as visible while this widget is mounted and [active]
/// and the app is in front (lifecycle `resumed`); unmounting, deactivating,
/// switching surah or the app going to the background hides it.
class ReadingTrackerScope extends ConsumerStatefulWidget {
  const ReadingTrackerScope({
    super.key,
    required this.child,
    this.active = true,
  });

  final Widget child;

  /// False while the reader is mounted but not shown (another pane on top).
  final bool active;

  @override
  ConsumerState<ReadingTrackerScope> createState() =>
      _ReadingTrackerScopeState();
}

class _ReadingTrackerScopeState extends ConsumerState<ReadingTrackerScope>
    with WidgetsBindingObserver {
  late final ReadingSessionTracker _tracker; // ref is unusable in dispose()
  ({int surah, int first, int last})? _onScreen;
  bool _inFront = true;

  @override
  void initState() {
    super.initState();
    _tracker = ref.read(readingTrackerProvider);
    final state = WidgetsBinding.instance.lifecycleState;
    _inFront = state == null || state == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inFront = state == AppLifecycleState.resumed;
    _report();
  }

  @override
  void didUpdateWidget(ReadingTrackerScope old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _report();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tracker.hide();
    super.dispose();
  }

  void _report() {
    final v = _onScreen;
    if (_inFront && widget.active && v != null) {
      _tracker.show(v.surah, v.first, v.last);
    } else {
      _tracker.hide();
    }
  }

  bool _onMetrics(ScrollMetrics m, int depth) {
    if (depth != 0) return false; // only the reader's own list
    final ayahs = ref.read(currentAyahsProvider);
    final list = ayahs.valueOrNull;
    final surah = ref.read(selectedSurahNumberProvider);
    if (ayahs.isLoading || list == null || list.isEmpty) return false;
    if (list.first.surahNumber != surah) return false;
    final r = visibleIndexRange(
      pixels: m.pixels,
      maxScrollExtent: m.maxScrollExtent,
      viewport: m.viewportDimension,
      count: list.length,
    );
    _onScreen = (
      surah: surah,
      first: list[r.first].ayahNumber,
      last: list[r.last].ayahNumber,
    );
    _report();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // A new surah: what was on screen belongs to the old one.
    ref.listen(selectedSurahNumberProvider, (_, __) {
      _onScreen = null;
      _report();
    });
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _onMetrics(n.metrics, n.depth),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _onMetrics(n.metrics, n.depth),
        child: widget.child,
      ),
    );
  }
}
