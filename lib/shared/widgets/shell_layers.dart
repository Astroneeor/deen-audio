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
/// Esc closes one thing at a time, top first: a dialog or the search (their
/// routes handle it), then the queue panel where it lies over the content,
/// then the now-playing view, and only then whatever the screen itself
/// binds to Esc (an open hadith, say). It works wherever keyboard focus is.
///
/// A queue pinned beside the content in a wide window is not a layer: Esc
/// passes it by, and its own buttons close it.
///
/// With [compact] (the phone layout, where [child] is the whole shell) there
/// is no queue panel: the now-playing view covers everything, and the queue
/// is a bottom sheet, a route like any dialog.
class ShellLayers extends ConsumerStatefulWidget {
  const ShellLayers({super.key, required this.child, this.compact = false});

  final Widget child;
  final bool compact;

  @override
  ConsumerState<ShellLayers> createState() => _ShellLayersState();
}

class _ShellLayersState extends ConsumerState<ShellLayers> {
  // An early handler, not a HardwareKeyboard one: only here does "handled"
  // keep the key from the focused widget, so one Esc closes one thing.
  @override
  void initState() {
    super.initState();
    FocusManager.instance.addEarlyKeyEventHandler(_onKey);
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_onKey);
    super.dispose();
  }

  KeyEventResult _onKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    if (!mounted || _popupOpen()) return KeyEventResult.ignored;
    final width = context.size?.width;
    final layers = [
      if (!widget.compact && (width == null || !QueuePanelHost.pushes(width)))
        queuePanelOpenProvider,
      nowPlayingOpenProvider,
    ];
    for (final layer in layers) {
      final open = ref.read(layer.notifier);
      if (open.state) {
        open.state = false;
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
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
  Widget build(BuildContext context) {
    final layered = NowPlayingLayer(child: widget.child);
    return widget.compact ? layered : QueuePanelHost(child: layered);
  }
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
