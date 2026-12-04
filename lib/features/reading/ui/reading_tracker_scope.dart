import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quran/providers/quran_providers.dart';
import '../data/reading_session_tracker.dart';
import '../data/visible_ayahs.dart';
import '../providers/reading_providers.dart';

/// Wraps the ayah reader and reports to the [ReadingSessionTracker] which
/// ayahs are on screen, as the reader measures them ([visibleAyahsProvider]:
/// the same source the last-read position uses).
///
/// The reader counts as visible while this widget is mounted, [active], on
/// the tab being shown, and the app is in front (lifecycle `resumed`).
/// Anything else hides it: unmounting, deactivating, switching surah, the
/// app going to the background, and switching to another tab. Tabs are kept
/// mounted when they are left, so that last case is read from [TickerMode],
/// which the shell turns off for every tab but the one on screen.
class ReadingTrackerScope extends ConsumerStatefulWidget {
  const ReadingTrackerScope({
    super.key,
    required this.child,
    this.active = true,
  });

  final Widget child;

  /// False while the reader is mounted but not shown (another pane or the
  /// now-playing view on top).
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
  bool _onShownTab = true;

  @override
  void initState() {
    super.initState();
    _tracker = ref.read(readingTrackerProvider);
    // The reader may already have measured (this scope mounted later).
    final v = ref.read(visibleAyahsProvider);
    if (v != null && v.surah == ref.read(selectedSurahNumberProvider)) {
      _onScreen = (surah: v.surah, first: v.first, last: v.last);
    }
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown != _onShownTab) {
      _onShownTab = shown;
      _report();
    }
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
    if (_inFront && _onShownTab && widget.active && v != null) {
      _tracker.show(v.surah, v.first, v.last);
    } else {
      _tracker.hide();
    }
  }

  void _onVisible(VisibleAyahs? v) {
    final surah = ref.read(selectedSurahNumberProvider);
    _onScreen = v == null || v.surah != surah
        ? null
        : (surah: v.surah, first: v.first, last: v.last);
    _report();
  }

  @override
  Widget build(BuildContext context) {
    // A new surah: what was on screen belongs to the old one.
    ref.listen(selectedSurahNumberProvider, (_, __) {
      _onScreen = null;
      _report();
    });
    ref.listen(visibleAyahsProvider, (_, v) => _onVisible(v));
    return widget.child;
  }
}
