import 'package:flutter/material.dart';

import '../../core/theme/sakina_tokens.dart';

/// A shimmering loading placeholder box.
///
/// Use [width] and [height] to size the box to match the content it replaces.
/// Set [width] to [double.infinity] for full-width rows.
class ShimmerBox extends StatefulWidget {
  final double width;
  final double height;

  const ShimmerBox({super.key, required this.width, required this.height});

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        final t = _anim.value;
        return Container(
          width: widget.width == double.infinity ? null : widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: SakinaShape.radius,
            gradient: LinearGradient(
              begin: Alignment(-1.5 + 3.0 * t, 0),
              end: Alignment(-0.5 + 3.0 * t, 0),
              colors: [context.sk.raised, context.sk.rule, context.sk.raised],
            ),
          ),
        );
      },
    );
  }
}
