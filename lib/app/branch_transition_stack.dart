import 'package:flutter/material.dart';

import '../core/theme/sakina_tokens.dart';

/// Holds every tab (shell branch) alive, like an [IndexedStack], and fades
/// the incoming tab in while it settles up from [SakinaShape.space2] below;
/// the outgoing tab fades out over the same time. Inactive tabs are
/// offstage, their tickers paused and their focus excluded, but their state
/// (scroll offsets, loaded data, open panes) is kept.
///
/// Every branch is always wrapped in the same widgets, so switching tabs
/// never remounts one. With "reduce motion" on, tabs switch instantly.
class BranchTransitionStack extends StatefulWidget {
  const BranchTransitionStack({
    super.key,
    required this.index,
    required this.children,
  });

  /// How long a tab switch takes: inside CLAUDE.md's 200–300 ms, between
  /// [SakinaShape.fade] and [SakinaShape.settle], on [SakinaShape.ease].
  static const duration = Duration(milliseconds: 220);

  final int index;
  final List<Widget> children;

  @override
  State<BranchTransitionStack> createState() => _BranchTransitionStackState();
}

class _BranchTransitionStackState extends State<BranchTransitionStack>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: BranchTransitionStack.duration,
    value: 1,
  );
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: SakinaShape.ease,
  );
  int? _leaving;

  @override
  void didUpdateWidget(BranchTransitionStack old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _leaving = null;
      _controller.value = 1;
      return;
    }
    _leaving = old.index;
    _controller.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _leaving = null);
    });
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  Widget _branch(int i) {
    final active = i == widget.index;
    final leaving = i == _leaving;
    final Animation<double> opacity = active
        ? _curve
        : leaving
        ? ReverseAnimation(_curve)
        : kAlwaysCompleteAnimation;
    return Offstage(
      offstage: !active && !leaving,
      child: TickerMode(
        enabled: active,
        child: ExcludeFocus(
          excluding: !active,
          child: IgnorePointer(
            ignoring: !active,
            child: FadeTransition(
              opacity: opacity,
              child: AnimatedBuilder(
                animation: opacity,
                builder: (_, child) => Transform.translate(
                  offset: Offset(
                    0,
                    active ? (1 - _curve.value) * SakinaShape.space2 : 0,
                  ),
                  child: child,
                ),
                child: widget.children[i],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [for (var i = 0; i < widget.children.length; i++) _branch(i)],
    );
  }
}
