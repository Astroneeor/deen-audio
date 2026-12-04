import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../features/library/ui/queue/queue_panel.dart';
import '../../../features/library/ui/queue/queue_panel_host.dart';

/// In the compact layout the queue is a bottom sheet, not a side panel. This
/// shows the sheet while [queuePanelOpenProvider] is true, so the queue
/// button, the queue's own close button and anything else that opens the
/// queue work as they do on desktop. Dragging the sheet down, tapping
/// outside it or going back closes it (and clears the provider).
class CompactQueueSheetHost extends ConsumerStatefulWidget {
  const CompactQueueSheetHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<CompactQueueSheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends ConsumerState<CompactQueueSheetHost> {
  ModalBottomSheetRoute<void>? _route;

  @override
  void initState() {
    super.initState();
    // The window was narrowed with the queue open.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync(ref.read(queuePanelOpenProvider));
    });
  }

  @override
  void dispose() {
    // The window was widened with the sheet open: the side panel takes over.
    final route = _route;
    _route = null;
    if (route != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _remove(route));
    }
    super.dispose();
  }

  static void _remove(ModalBottomSheetRoute<void> route) {
    if (!route.isActive) return;
    final navigator = route.navigator!;
    route.isCurrent ? navigator.pop() : navigator.removeRoute(route);
  }

  void _sync(bool open) {
    if (open && _route == null) {
      final sk = context.sk;
      final route = ModalBottomSheetRoute<void>(
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: sk.surface,
        shape: RoundedRectangleBorder(
          borderRadius: SakinaShape.radius,
          side: BorderSide(color: sk.rule),
        ),
        clipBehavior: Clip.antiAlias,
        builder: (context) => const CompactQueueSheet(),
      );
      _route = route;
      Navigator.of(context, rootNavigator: true).push(route).whenComplete(() {
        if (_route != route) return;
        _route = null;
        if (mounted) ref.read(queuePanelOpenProvider.notifier).state = false;
      });
    } else if (!open && _route != null) {
      final route = _route!;
      _route = null;
      _remove(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(queuePanelOpenProvider, (_, open) => _sync(open));
    return widget.child;
  }
}

/// The queue as a bottom sheet: the same [QueuePanel] (reorder by the drag
/// handle, remove, tap to play), three quarters of the screen tall.
class CompactQueueSheet extends StatelessWidget {
  const CompactQueueSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).height;
    return SizedBox(
      height: math.max(280, screen * 0.75),
      // The sheet's surface reaches the bottom edge; its list stops above
      // the home indicator.
      child: const SafeArea(top: false, child: QueuePanel()),
    );
  }
}
