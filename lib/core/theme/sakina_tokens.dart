import 'package:flutter/material.dart';

/// Sakina design tokens (night = dark, manuscript = light).
///
/// Values come from the Sakina prayer-times design (tokens.json /
/// preview/tokens.css): brand sand #E5DBC5, midnight #142D32, malachite
/// #28675B and brass #B89A5E, plus derived tones wherever a brand colour
/// fails as text (brass on sand is 1.95:1, malachite on midnight 2.19:1).
/// Every text pair below keeps the contrast the Sakina token file requires.
@immutable
class SakinaTokens extends ThemeExtension<SakinaTokens> {
  const SakinaTokens({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.raised,
    required this.rule,
    required this.text,
    required this.textMuted,
    required this.accentFill,
    required this.onAccent,
    required this.accentText,
    required this.brass,
    required this.brassText,
    required this.nowMark,
    required this.alertText,
    required this.focusRing,
  });

  final Brightness brightness;

  /// Page background.
  final Color bg;

  /// Sidebar, cards and panels (one step off the page).
  final Color surface;

  /// Selected rows, inputs, raised chips.
  final Color raised;

  /// Hairline rules and borders.
  final Color rule;

  final Color text;
  final Color textMuted;

  /// Malachite fill behind text ([onAccent]); never used as text.
  final Color accentFill;
  final Color onAccent;

  /// Malachite as readable text / icon / mark on [bg].
  final Color accentText;

  /// Brass decoration (rules, current-item edge). Never text on manuscript.
  final Color brass;

  /// Brass tone that is readable as text on [bg].
  final Color brassText;

  /// The "now" star / currently playing mark.
  final Color nowMark;

  /// Terracotta: errors and unavailable states only.
  final Color alertText;
  final Color focusRing;

  bool get isDark => brightness == Brightness.dark;

  static const night = SakinaTokens(
    brightness: Brightness.dark,
    bg: Color(0xFF142D32),
    surface: Color(0xFF1A383E),
    raised: Color(0xFF21454B),
    rule: Color(0xFF3A6166),
    text: Color(0xFFE5DBC5),
    textMuted: Color(0xFFAEB8A8),
    accentFill: Color(0xFF28675B),
    onAccent: Color(0xFFF2ECDD),
    accentText: Color(0xFF7FC4AE),
    brass: Color(0xFFB89A5E),
    brassText: Color(0xFFC9AD72),
    nowMark: Color(0xFFDDC48E),
    alertText: Color(0xFFE49A7C),
    focusRing: Color(0xFFC9AD72),
  );

  static const manuscript = SakinaTokens(
    brightness: Brightness.light,
    bg: Color(0xFFE5DBC5),
    surface: Color(0xFFEFE8D6),
    raised: Color(0xFFF6F1E4),
    rule: Color(0xFFA8986F),
    text: Color(0xFF142D32),
    textMuted: Color(0xFF3F5557),
    accentFill: Color(0xFF28675B),
    onAccent: Color(0xFFF6F1E4),
    accentText: Color(0xFF1F5449),
    brass: Color(0xFFB89A5E),
    brassText: Color(0xFF62501F),
    nowMark: Color(0xFF62501F),
    alertText: Color(0xFF8A3518),
    focusRing: Color(0xFF142D32),
  );

  @override
  SakinaTokens copyWith({Color? bg}) => SakinaTokens(
    brightness: brightness,
    bg: bg ?? this.bg,
    surface: surface,
    raised: raised,
    rule: rule,
    text: text,
    textMuted: textMuted,
    accentFill: accentFill,
    onAccent: onAccent,
    accentText: accentText,
    brass: brass,
    brassText: brassText,
    nowMark: nowMark,
    alertText: alertText,
    focusRing: focusRing,
  );

  @override
  SakinaTokens lerp(SakinaTokens? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return SakinaTokens(
      brightness: t < 0.5 ? brightness : other.brightness,
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      raised: l(raised, other.raised),
      rule: l(rule, other.rule),
      text: l(text, other.text),
      textMuted: l(textMuted, other.textMuted),
      accentFill: l(accentFill, other.accentFill),
      onAccent: l(onAccent, other.onAccent),
      accentText: l(accentText, other.accentText),
      brass: l(brass, other.brass),
      brassText: l(brassText, other.brassText),
      nowMark: l(nowMark, other.nowMark),
      alertText: l(alertText, other.alertText),
      focusRing: l(focusRing, other.focusRing),
    );
  }
}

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
class SakinaType {
  SakinaType._();

  static const String display = 'Noto Serif';
  static const String text = 'Noto Sans';
  static const String arabic = 'Noto Naskh Arabic';

  static const double xs = 12, sm = 14, md = 16, lg = 20, xl = 28, xxl = 44;
  static const double leadingArabic = 1.8;
}

extension SakinaContext on BuildContext {
  /// Tokens of the active theme; falls back to night when a test or an
  /// early error screen has no Sakina theme installed.
  SakinaTokens get sk =>
      Theme.of(this).extension<SakinaTokens>() ?? SakinaTokens.night;

  /// Serif display style for headings and names.
  TextStyle display(double size, {FontWeight? weight, Color? color}) =>
      TextStyle(
        fontFamily: SakinaType.display,
        fontSize: size,
        fontWeight: weight ?? FontWeight.w400,
        height: 1.2,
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
}
