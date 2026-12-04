import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/sakina_tokens.dart';
import '../layout/compact_layout.dart';

/// One row of a context menu. A null [onSelected] shows it disabled.
class ContextMenuAction {
  const ContextMenuAction({
    required this.label,
    required this.icon,
    required this.onSelected,
    this.dividerBefore = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onSelected;

  /// Draws a hairline above this row (groups related actions).
  final bool dividerBefore;
}

/// Opens [actions] as a menu whose corner sits at [globalPosition] (the
/// pointer), flipping to stay inside the window. Arrow keys, Enter and
/// Escape work as in any Material menu.
Future<void> showContextMenuAt(
  BuildContext context,
  Offset globalPosition,
  List<ContextMenuAction> actions,
) async {
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final local = overlay.globalToLocal(globalPosition);
  final chosen = await showMenu<int>(
    context: context,
    position: RelativeRect.fromRect(
      Rect.fromLTWH(local.dx, local.dy, 0, 0),
      Offset.zero & overlay.size,
    ),
    popUpAnimationStyle: AnimationStyle(duration: SakinaShape.fade),
    items: [
      for (var i = 0; i < actions.length; i++) ...[
        if (actions[i].dividerBefore) const PopupMenuDivider(height: 9),
        PopupMenuItem<int>(
          value: i,
          // Rows a finger can hit on a phone.
          height: context.isCompact ? 48 : 36,
          enabled: actions[i].onSelected != null,
          child: _Row(action: actions[i]),
        ),
      ],
    ],
  );
  if (chosen != null) actions[chosen].onSelected?.call();
}

class _Row extends StatelessWidget {
  const _Row({required this.action});

  final ContextMenuAction action;

  @override
  Widget build(BuildContext context) {
    final enabled = action.onSelected != null;
    final color = enabled ? context.sk.text : context.sk.textMuted;
    return Row(
      children: [
        Icon(
          action.icon,
          size: 16,
          color: enabled ? context.sk.textMuted : color,
        ),
        const SizedBox(width: SakinaShape.space3),
        Flexible(
          child: Text(
            action.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: color),
          ),
        ),
      ],
    );
  }
}

/// A "more" button that opens [actions] as a menu under itself: the way
/// into a row's context menu where there is no right-click (and long-press
/// is not something anyone discovers). At least 44 px square.
class ContextMenuButton extends StatelessWidget {
  const ContextMenuButton({
    super.key,
    required this.actions,
    this.tooltip = 'More',
  });

  /// Built when the menu opens, so it reflects the current state.
  final List<ContextMenuAction> Function() actions;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      icon: const Icon(Icons.more_vert, size: 20),
      color: context.sk.textMuted,
      visualDensity: VisualDensity.standard,
      constraints: const BoxConstraints(
        minWidth: compactTapTarget,
        minHeight: compactTapTarget,
      ),
      onPressed: () {
        final box = context.findRenderObject();
        if (box is! RenderBox || !box.hasSize) return;
        showContextMenuAt(
          context,
          box.localToGlobal(box.size.bottomRight(Offset.zero)),
          actions(),
        );
      },
    );
  }
}

/// Gives [child] a context menu: right-click and long-press open it at the
/// pointer; with focus inside [child], Shift+F10 or the context-menu key
/// opens it at the child's centre.
class ContextMenuRegion extends StatelessWidget {
  const ContextMenuRegion({
    super.key,
    required this.actions,
    required this.child,
  });

  /// Built when the menu opens, so it reflects the current state.
  final List<ContextMenuAction> Function() actions;
  final Widget child;

  void _openAtCentre(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    showContextMenuAt(
      context,
      box.localToGlobal(box.size.center(Offset.zero)),
      actions(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f10, shift: true): () =>
            _openAtCentre(context),
        const SingleActivator(LogicalKeyboardKey.contextMenu): () =>
            _openAtCentre(context),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onSecondaryTapDown: (d) =>
            showContextMenuAt(context, d.globalPosition, actions()),
        onLongPressStart: (d) =>
            showContextMenuAt(context, d.globalPosition, actions()),
        child: child,
      ),
    );
  }
}
