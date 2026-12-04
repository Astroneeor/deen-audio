import 'dart:ui' show FlutterView;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The one layout breakpoint: a window narrower than this gets the compact
/// (phone) layout: bottom navigation, mini player, full-screen now playing
/// and search. In practice only the web app gets this narrow (the desktop
/// window's minimum is 880 px).
const double compactBreakpoint = 600;

/// A window from [compactBreakpoint] up to this wide (a tablet, a phone on
/// its side) gets the desktop layout with the sidebar as its icon rail,
/// whatever the saved choice: there is no room for the labels. The desktop
/// window's minimum (880 px) is wider, so it is never affected.
const double railBreakpoint = 800;

/// The least size of anything tappable in the compact layout.
const double compactTapTarget = 44;

/// Whether a window [width] logical pixels wide uses the compact layout.
bool isCompactWidth(double width) => width < compactBreakpoint;

extension CompactLayoutContext on BuildContext {
  /// Whether this window uses the compact layout. Widgets read this (it
  /// rebuilds them when the window crosses the breakpoint); code without a
  /// context reads [isCompactProvider].
  bool get isCompact => isCompactWidth(MediaQuery.sizeOf(this).width);

  /// Whether this window is too narrow for the sidebar's labels (see
  /// [railBreakpoint]).
  bool get forcesRail => MediaQuery.sizeOf(this).width < railBreakpoint;
}

/// Provides whether the window uses the compact (phone) layout, for code
/// that has no BuildContext; follows the window as it is resized. Widgets
/// can use `context.isCompact`, which always agrees with it.
final isCompactProvider = NotifierProvider<CompactLayoutNotifier, bool>(
  CompactLayoutNotifier.new,
);

/// Watches the window's size and holds whether it is compact.
class CompactLayoutNotifier extends Notifier<bool> with WidgetsBindingObserver {
  FlutterView? get _view =>
      WidgetsBinding.instance.platformDispatcher.implicitView ??
      WidgetsBinding.instance.platformDispatcher.views.firstOrNull;

  bool _read() {
    final view = _view;
    if (view == null) return false;
    return isCompactWidth(view.physicalSize.width / view.devicePixelRatio);
  }

  @override
  bool build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(this));
    return _read();
  }

  @override
  void didChangeMetrics() => state = _read();
}
