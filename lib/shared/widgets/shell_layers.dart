import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/library/ui/queue/queue_panel_host.dart';
import '../../features/now_playing/providers/now_playing_providers.dart';
import '../../features/now_playing/ui/now_playing_layer.dart';

/// The content area's layers, bottom to top:
///
///   1. the screen (the active tab),
///   2. the now-playing view, which covers the screen,
///   3. the queue panel, beside or over whichever of those is showing.
///
/// Dialogs, menus and the search are routes, so they sit above all three.
///
/// Esc closes one layer at a time, top first: a dialog or the search (their
/// routes handle it), then the queue panel, then the now-playing view. It
/// works wherever keyboard focus is.
class ShellLayers extends ConsumerStatefulWidget {
  const ShellLayers({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ShellLayers> createState() => _ShellLayersState();
}

class _ShellLayersState extends ConsumerState<ShellLayers> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return false;
    }
    if (!mounted || _popupOpen()) return false;
    for (final layer in [queuePanelOpenProvider, nowPlayingOpenProvider]) {
      final open = ref.read(layer.notifier);
      if (open.state) {
        open.state = false;
        return true;
      }
    }
    return false;
  }

  /// True when the route holding keyboard focus is a dialog, sheet or menu.
  bool _popupOpen() {
    final focus = FocusManager.instance.primaryFocus?.context;
    if (focus != null && focus.mounted) {
      return ModalRoute.of(focus) is PopupRoute;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      QueuePanelHost(child: NowPlayingLayer(child: widget.child));
}

/// Shows the screen at [route], closing the now-playing view if it covers
/// the content: choosing a tab (even the current one) or a search result
/// means "show me that screen".
void showScreen(BuildContext context, String route) {
  ProviderScope.containerOf(
    context,
    listen: false,
  ).read(nowPlayingOpenProvider.notifier).state = false;
  GoRouter.of(context).go(route);
}
