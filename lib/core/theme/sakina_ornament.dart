import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'sakina_tokens.dart';

/// Eight-pointed star (two overlaid squares): Sakina's "now" mark.
Path sakinaStarPath(Offset c, double r) {
  final path = Path();
  for (var i = 0; i < 16; i++) {
    final a = -math.pi / 2 + i * math.pi / 8;
    final rr = i.isEven ? r : r * 0.7;
    final p = Offset(c.dx + rr * math.cos(a), c.dy + rr * math.sin(a));
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    sakinaStarPath(size.center(Offset.zero), size.shortestSide / 2),
    Paint()..color = color,
  );
  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}

/// A filled eight-pointed star in [color] (default: the "now" mark colour).
class SakinaStar extends StatelessWidget {
  const SakinaStar({super.key, this.size = 20, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _StarPainter(color ?? context.sk.brass),
    ),
  );
}

class _BandPainter extends CustomPainter {
  _BandPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final cell = size.height;
    final n = (size.width / cell).ceil();
    canvas.clipRect(Offset.zero & size);
    for (var i = 0; i < n; i++) {
      canvas.drawPath(
        sakinaStarPath(Offset(cell * i + cell / 2, cell / 2), cell / 2 - 1),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BandPainter old) => old.color != color;
}

/// A hairline row of outlined eight-pointed stars, the Sakina page band.
class SakinaBand extends StatelessWidget {
  const SakinaBand({super.key, this.height = 18});
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _BandPainter(context.sk.rule)),
    ),
  );
}
