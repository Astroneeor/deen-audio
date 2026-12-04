import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../layout/compact_layout.dart';

/// Applies a tab's URL to its state: [page] is the segment after the tab's
/// path (null at the tab itself), [uri] the whole location, [compact]
/// whether the window uses the phone layout, and [entering] whether the tab
/// has just been switched to (or the app opened at it) rather than moved
/// within. Returns a location to go to instead, else null: the page the
/// state already has open when the tab is entered at its own path, or a
/// fallback when the URL names something that cannot be shown.
typedef RouteApply =
    String? Function(
      String? page,
      Uri uri, {
      required bool compact,
      required bool entering,
    });

/// The [RouteApply] of a tab that is a list with one page under it (a
/// playlist, an adhkar chapter): a page in the URL is opened with [open];
/// the tab's own path closes the page on a phone ([compact]), where it
/// covers the list, and changes nothing in a desktop window, where both
/// show. Entering the tab keeps what it had open, at [location].
String? applyListRoute(
  String? page, {
  required bool compact,
  required bool entering,
  required String Function() location,
  required void Function(String page) open,
  required void Function() close,
}) {
  if (page != null) {
    open(page);
  } else if (entering) {
    return location();
  } else if (compact) {
    close();
  }
  return null;
}

/// Shows the tab at [base] with whatever its state has open: goes to it
/// from another tab (its [RouteMirror] then moves on to the open page), and
/// leaves the URL to the mirror when the tab is already showing.
void goToTab(GoRouter router, String base) {
  final path = router.routerDelegate.currentConfiguration.uri.path;
  if (path != base && !path.startsWith('$base/')) router.go(base);
}

/// Keeps one tab's URL and its "what is open" state in step, both ways:
///
/// - when the state asks for another location ([location] changes while
///   this tab is showing) the router goes there, so opening a surah or a
///   playlist is a step in the browser's history;
/// - when the URL changes for any other reason (browser back, the system
///   back gesture, a deep link, a tab chosen in the navigation) [onRoute]
///   applies it to the state. Switching to the tab keeps what it had open
///   (see [RouteApply]); going to the tab's own path from inside it (back,
///   or its entry in the navigation) is its first page.
///
/// The screen itself only ever reads the state. Without a router above it
/// (a widget test of one screen) this does nothing.
class RouteMirror extends ConsumerStatefulWidget {
  const RouteMirror({
    super.key,
    required this.base,
    required this.location,
    required this.onRoute,
    required this.child,
  });

  /// The tab's path (an `AppRoutes` constant).
  final String base;

  /// The location the state asks for: [base], or a page under it.
  final ProviderListenable<String> location;
  final RouteApply onRoute;
  final Widget child;

  @override
  ConsumerState<RouteMirror> createState() => _RouteMirrorState();
}

class _RouteMirrorState extends ConsumerState<RouteMirror> {
  GoRouter? _router;

  /// The last URL of this tab that was applied; null while another tab is
  /// showing, so coming back applies it again.
  Uri? _seen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.maybeOf(context);
    if (identical(router, _router)) return;
    _router?.routerDelegate.removeListener(_onRoute);
    _router = router;
    router?.routerDelegate.addListener(_onRoute);
    _onRoute();
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  bool _mine(Uri uri) =>
      uri.path == widget.base || uri.path.startsWith('${widget.base}/');

  Uri? get _now => _router?.routerDelegate.currentConfiguration.uri;

  void _onRoute() {
    final uri = _now;
    if (uri == null || !_mine(uri)) {
      _seen = null;
      return;
    }
    if (uri == _seen) return;
    final entering = _seen == null;
    _seen = uri;
    // Providers cannot change while the tree builds: right after.
    Future.microtask(() {
      if (!mounted || _now != uri) return;
      final segments = uri.pathSegments;
      final to = widget.onRoute(
        segments.length > 1 ? segments[1] : null,
        uri,
        compact: ref.read(isCompactProvider),
        entering: entering,
      );
      if (to != null && to != '$uri') _router?.go(to);
    });
  }

  void _onState(String location) {
    final uri = _now;
    // Another tab is showing: its URL stays.
    if (uri == null || !_mine(uri) || uri.path == location) return;
    _router?.go(location);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(widget.location, (_, next) => _onState(next));
    return widget.child;
  }
}
