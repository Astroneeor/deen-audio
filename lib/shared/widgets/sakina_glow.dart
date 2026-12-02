import 'package:flutter/material.dart';

import '../../core/theme/sakina_tokens.dart';

/// The Sakina glow: a soft halo (two centred blurs, no offset) in the
/// theme's [SakinaTokens.glow] colour. [strength] 0 gives no shadows at all.
///
/// Use it only on focal Arabic text (the ayah being recited, an ayah reached
/// from search, the surah title); one glowing element per view.
List<Shadow> sakinaGlow(SakinaTokens t, double strength) {
  if (strength <= 0) return const [];
  final a = t.glow.a * strength.clamp(0.0, 1.0);
  return [
    Shadow(color: t.glow.withValues(alpha: a), blurRadius: 12),
    Shadow(color: t.glow.withValues(alpha: a * 0.55), blurRadius: 30),
  ];
}

/// Lights every [SakinaGlowText] below it (e.g. an ayah reached from search)
/// without that text knowing why.
class SakinaGlowScope extends InheritedWidget {
  const SakinaGlowScope({super.key, required this.lit, required super.child});

  final bool lit;

  static bool litOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SakinaGlowScope>()?.lit ??
      false;

  @override
  bool updateShouldNotify(SakinaGlowScope old) => old.lit != lit;
}

/// Text that glows while [active] (or while an enclosing [SakinaGlowScope] is
/// lit). The halo fades in and out over [SakinaShape.settle]; layout never
/// changes, since shadows paint outside the text box.
class SakinaGlowText extends StatelessWidget {
  const SakinaGlowText(
    this.text, {
    super.key,
    required this.style,
    this.active = true,
    this.strength = 1,
    this.textAlign,
    this.textDirection,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle style;
  final bool active;

  /// Peak halo strength, 0–1. Titles use less than the reciting ayah.
  final double strength;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final lit = active || SakinaGlowScope.litOf(context);
    final t = context.sk;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: lit ? strength : 0),
      duration: SakinaShape.settle,
      curve: SakinaShape.ease,
      builder: (context, v, _) => Text(
        text,
        style: style.copyWith(shadows: sakinaGlow(t, v)),
        textAlign: textAlign,
        textDirection: textDirection,
        maxLines: maxLines,
        overflow: overflow,
      ),
    );
  }
}
