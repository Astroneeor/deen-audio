import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';

/// A tooltip: [label] with its shortcut [keys] in brackets, or [label]
/// alone where no keyboard is expected (a phone or tablet).
String keyHint(WidgetRef ref, String label, String keys) =>
    ref.watch(
      platformCapabilitiesProvider.select((c) => c.hasKeyboardShortcuts),
    )
    ? '$label ($keys)'
    : label;

/// A square player-bar button with hover, focus and pressed states, a
/// tooltip, and a dimmed look when disabled ([onPressed] null).
///
/// [filled] is the primary (play / pause) style: a malachite tile.
/// [active] marks a toggle that is on (shuffle, repeat, a running timer).
class PlayerButton extends StatefulWidget {
  const PlayerButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    this.icon,
    this.child,
    this.size = 32,
    this.iconSize = 18,
    this.filled = false,
    this.active = false,
  }) : assert(icon != null || child != null);

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Shown instead of [icon] (e.g. a speed label).
  final Widget? child;
  final double size;
  final double iconSize;
  final bool filled;
  final bool active;

  @override
  State<PlayerButton> createState() => _PlayerButtonState();
}

class _PlayerButtonState extends State<PlayerButton> {
  bool _hover = false, _focus = false, _pressed = false;

  bool get _enabled => widget.onPressed != null;

  void _activate() => widget.onPressed?.call();

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final base = widget.filled ? sk.accentFill : Colors.transparent;
    final ink = widget.filled ? sk.onAccent : sk.text;
    final overlay = !_enabled
        ? 0.0
        : _pressed
        ? 0.16
        : _hover
        ? 0.08
        : 0.0;
    final bg = Color.alphaBlend(ink.withValues(alpha: overlay), base);
    final fg = !_enabled
        ? (widget.filled ? sk.onAccent : sk.textMuted).withValues(alpha: 0.38)
        : widget.filled
        ? sk.onAccent
        : widget.active
        ? sk.accentText
        : (_hover || _focus ? sk.text : sk.textMuted);

    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: Semantics(
        button: true,
        enabled: _enabled,
        toggled: widget.active ? true : null,
        label: widget.tooltip,
        child: FocusableActionDetector(
          enabled: _enabled,
          mouseCursor: _enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onShowHoverHighlight: (v) => setState(() => _hover = v),
          onShowFocusHighlight: (v) => setState(() => _focus = v),
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          },
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => _activate(),
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
            onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
            onTapCancel: () => setState(() => _pressed = false),
            onTap: _enabled ? _activate : null,
            child: AnimatedContainer(
              duration: SakinaShape.fade,
              curve: SakinaShape.ease,
              constraints: BoxConstraints(
                minWidth: widget.size,
                minHeight: widget.size,
              ),
              height: widget.size,
              padding: widget.child == null
                  ? null
                  : const EdgeInsets.symmetric(horizontal: SakinaShape.space2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: SakinaShape.radius,
                border: Border.all(
                  color: _focus ? sk.focusRing : Colors.transparent,
                  width: SakinaShape.ruleStrong,
                ),
              ),
              child: AnimatedScale(
                scale: _pressed ? 0.94 : 1,
                duration: SakinaShape.fade,
                curve: SakinaShape.ease,
                child: IconTheme.merge(
                  data: IconThemeData(color: fg, size: widget.iconSize),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      color: fg,
                      fontSize: SakinaType.xs,
                      fontWeight: FontWeight.w600,
                    ),
                    child: widget.child ?? Icon(widget.icon),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
