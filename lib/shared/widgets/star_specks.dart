import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/sakina_tokens.dart';

/// Whether the star-speck texture is shown below this point. Placed above
/// the app's routes from the Appearance setting; absent means shown.
class SakinaTexture extends InheritedWidget {
  const SakinaTexture({super.key, required this.specks, required super.child});

  final bool specks;

  static bool specksOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SakinaTexture>()?.specks ??
      true;

  @override
  bool updateShouldNotify(SakinaTexture old) => old.specks != specks;
}

/// One speck in unit space: position (0–1), size class and brightness.
@immutable
class Speck {
  const Speck(this.x, this.y, this.kind, this.alpha);
  final double x, y;

  /// 0: 1 px dot, 1: 2 px square, 2: small four-point twinkle.
  final int kind;
  final double alpha;
}

/// The fixed speck field for [seed]: always the same specks in the same
/// order, so frames are stable and only a prefix is drawn on small areas.
List<Speck> speckField(int seed) => _fields.putIfAbsent(seed, () {
  final r = math.Random(seed);
  return List.unmodifiable([
    for (var i = 0; i < _maxSpecks; i++)
      Speck(r.nextDouble(), r.nextDouble(), switch (r.nextDouble()) {
        < 0.06 => 2,
        < 0.30 => 1,
        _ => 0,
      }, 0.22 + r.nextDouble() * 0.5),
  ]);
});

const _maxSpecks = 90;
final _fields = <int, List<Speck>>{};

/// How many specks an area gets: very sparse, about one per 110×110 px.
int speckCount(Size size, double density) =>
    (size.width * size.height / 12000 * density).round().clamp(0, _maxSpecks);

class _SpeckPainter extends CustomPainter {
  _SpeckPainter(this.seed, this.color, this.density);
  final int seed;
  final Color color;
  final double density;

  @override
  void paint(Canvas canvas, Size size) {
    final field = speckField(seed);
    final n = speckCount(size, density);
    final paint = Paint()..isAntiAlias = false;
    for (var i = 0; i < n; i++) {
      final s = field[i];
      // Whole pixels keep the specks crisp, like the pixel-night sky.
      final x = (s.x * size.width).floorToDouble();
      final y = (s.y * size.height).floorToDouble();
      paint.color = color.withValues(alpha: s.alpha);
      switch (s.kind) {
        case 0:
          canvas.drawRect(Rect.fromLTWH(x, y, 1, 1), paint);
        case 1:
          canvas.drawRect(Rect.fromLTWH(x, y, 2, 2), paint);
        default:
          canvas.drawRect(Rect.fromLTWH(x - 2, y, 5, 1), paint);
          canvas.drawRect(Rect.fromLTWH(x, y - 2, 1, 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_SpeckPainter old) =>
      old.seed != seed || old.color != color || old.density != density;
}

/// A very sparse, deterministic scatter of star specks behind [child], in
/// the theme's [SakinaTokens.speck] colour. Painted once into its own
/// [RepaintBoundary], so it costs nothing while the child changes.
///
/// Use only in the sidebar header, empty states and now playing — never
/// behind reading text. Hidden when [SakinaTexture] says so.
class StarSpecks extends StatelessWidget {
  const StarSpecks({
    super.key,
    required this.child,
    this.seed = 7,
    this.density = 1,
  });

  final Widget child;
  final int seed;
  final double density;

  @override
  Widget build(BuildContext context) {
    if (!SakinaTexture.specksOf(context)) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  key: const ValueKey('star-specks'),
                  painter: _SpeckPainter(seed, context.sk.speck, density),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
