import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';

/// One of the tasbih counter's targets (33, 99, ∞): a button that can be
/// reached with Tab, shows a focus ring, and says whether it is chosen.
class TasbihTargetChip extends StatefulWidget {
  const TasbihTargetChip({
    super.key,
    required this.target,
    required this.selected,
    required this.onTap,
  });

  /// Null counts without a limit.
  final int? target;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<TasbihTargetChip> createState() => _TasbihTargetChipState();
}

class _TasbihTargetChipState extends State<TasbihTargetChip> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final selected = widget.selected;
    final target = widget.target;
    final compact = context.isCompact;
    return Tooltip(
      message: target == null ? 'Count without a limit' : 'Count to $target',
      waitDuration: const Duration(milliseconds: 500),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onTap,
            onFocusChange: (f) => setState(() => _focused = f),
            borderRadius: SakinaShape.radius,
            focusColor: Colors.transparent,
            child: AnimatedContainer(
              duration: SakinaShape.fade,
              curve: SakinaShape.ease,
              // Finger-sized on a phone.
              constraints: BoxConstraints(
                minWidth: compact ? 56 : 0,
                minHeight: compact ? compactTapTarget : 0,
              ),
              alignment: compact ? Alignment.center : null,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: selected
                    ? sk.accentText.withValues(alpha: 0.15)
                    : sk.raised,
                borderRadius: SakinaShape.radius,
                border: Border.all(
                  color: _focused
                      ? sk.focusRing
                      : selected
                      ? sk.accentText
                      : Colors.transparent,
                  width: SakinaShape.ruleStrong,
                ),
              ),
              // An icon for "no limit": the bundled fonts have no infinity
              // sign, and the web app draws an empty box for a missing one.
              child: target == null
                  ? Icon(
                      Icons.all_inclusive,
                      size: 20,
                      color: selected ? sk.accentText : sk.textMuted,
                    )
                  : Text(
                      '$target',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: selected ? sk.accentText : sk.textMuted,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
