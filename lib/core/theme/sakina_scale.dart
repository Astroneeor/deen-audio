import 'package:flutter/material.dart';

import 'sakina_tokens.dart';

/// Spacing (4 px base), shape and rule tokens from Sakina.
class SakinaShape {
  SakinaShape._();

  static const double space1 = 4, space2 = 8, space3 = 12, space4 = 16;
  static const double space5 = 24, space6 = 32;

  /// Corners are 2 px: geometry is square-and-diagonal.
  static const BorderRadius radius = BorderRadius.all(Radius.circular(2));
  static const double ruleHair = 1;
  static const double ruleStrong = 2;

  /// Motion: one easing curve, short durations.
  static const Duration settle = Duration(milliseconds: 320);
  static const Duration fade = Duration(milliseconds: 160);
  static const Curve ease = Cubic(0.2, 0, 0, 1);
}

/// Font families (bundled, SIL OFL 1.1) and the type scale.
///
/// The scale steps by roughly 1.25 (12 · 14 · 16 · 20 · 28 · 44); [meta] is
/// the one step below it, reserved for letter-spaced capitals labels.
class SakinaType {
  SakinaType._();

  static const String display = 'Noto Serif';
  static const String text = 'Noto Sans';
  static const String arabic = 'Noto Naskh Arabic';

  /// Bundled families tried, in order, for a character the style's own
  /// family lacks: Arabic inside Latin text, Latin punctuation inside Arabic
  /// text. Set on the theme's text styles, which every `Text` inherits from.
  /// Without it the desktop falls back to whatever the system has, and the
  /// web app (which has no system fonts) asks a font server for one.
  static const List<String> fallback = [arabic, text];

  static const double meta = 11;
  static const double xs = 12, sm = 14, md = 16, lg = 20, xl = 28, xxl = 44;
  static const double leadingArabic = 1.8;

  /// Tracking for capitals labels: wide enough to read as small caps.
  static const double labelTracking = 1.4;
}

extension SakinaContext on BuildContext {
  /// Tokens of the active theme; falls back to night when a test or an
  /// early error screen has no Sakina theme installed.
  SakinaTokens get sk =>
      Theme.of(this).extension<SakinaTokens>() ?? SakinaTokens.night;

  /// Serif display style for headings and names. Large sizes are set a
  /// touch tighter (leading and tracking) so headings read as one block.
  TextStyle display(double size, {FontWeight? weight, Color? color}) =>
      TextStyle(
        fontFamily: SakinaType.display,
        fontSize: size,
        fontWeight: weight ?? FontWeight.w400,
        height: size >= SakinaType.xl ? 1.12 : 1.2,
        letterSpacing: size >= SakinaType.xl ? -0.3 : 0,
        color: color ?? sk.text,
      );

  /// Arabic UI text (names, labels): Naskh, no tracking, generous leading.
  TextStyle arabicText(double size, {Color? color}) => TextStyle(
    fontFamily: SakinaType.arabic,
    fontSize: size,
    height: SakinaType.leadingArabic,
    letterSpacing: 0,
    color: color ?? sk.text,
  );

  /// Metadata label: bold sans capitals, widely tracked, brass by default.
  /// Pass the text through `toUpperCase()` (or use `SakinaLabel`).
  TextStyle metaLabel({Color? color, double size = SakinaType.meta}) =>
      TextStyle(
        fontFamily: SakinaType.text,
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: SakinaType.labelTracking,
        height: 1.3,
        color: color ?? sk.brassText,
      );
}
