import 'package:flutter/material.dart';

export 'sakina_scale.dart';

/// Sakina design tokens: night (dark teal), manuscript (light paper) and
/// layl (night sky: slate-navy, saffron, gold specks, sage).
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
    required this.ruleSoft,
    required this.glow,
    required this.speck,
    required this.markWash,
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

  /// Quiet hairline between rows of a list; [rule] stays for structure
  /// (panel edges, cards, inputs).
  final Color ruleSoft;

  /// Halo behind focal Arabic text (alpha included); see `SakinaGlowText`.
  final Color glow;

  /// Star specks in the sky texture (alpha applied by the painter).
  final Color speck;

  /// Wash behind a marked row (the ayah being recited); text keeps AA on it.
  final Color markWash;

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
    ruleSoft: Color(0xFF2C5156),
    glow: Color(0x73E9D3A0),
    speck: Color(0xFFDDC48E),
    markWash: Color(0x3828675B),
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
    ruleSoft: Color(0xFFC4B690),
    glow: Color(0x66C9A35A),
    speck: Color(0xFF8C7440),
    markWash: Color(0xFFF6F1E4),
  );

  /// Layl: a slate-navy night sky. One saffron accent used sparingly but
  /// boldly (fills, the now mark, focus), warm gold for brass, and a sage
  /// muted tone for secondary text and icons.
  static const layl = SakinaTokens(
    brightness: Brightness.dark,
    bg: Color(0xFF131A25),
    surface: Color(0xFF19212E),
    raised: Color(0xFF222B3A),
    rule: Color(0xFF3E4A5E),
    text: Color(0xFFECE5D3),
    textMuted: Color(0xFFA3AD95),
    accentFill: Color(0xFFEDA92C),
    onAccent: Color(0xFF131A25),
    accentText: Color(0xFFF2B544),
    brass: Color(0xFFC9A84C),
    brassText: Color(0xFFD6BA72),
    nowMark: Color(0xFFF5C55A),
    alertText: Color(0xFFEE9C82),
    focusRing: Color(0xFFF2B544),
    ruleSoft: Color(0xFF2E394A),
    glow: Color(0x80F7CF6E),
    speck: Color(0xFFD6BA72),
    // A lifted slate-navy (cool, in the palette), not a saffron tint: an
    // 8 % saffron wash read as muddy grey-brown on the navy ground.
    markWash: Color(0xFF1E2940),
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
    ruleSoft: ruleSoft,
    glow: glow,
    speck: speck,
    markWash: markWash,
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
      ruleSoft: l(ruleSoft, other.ruleSoft),
      glow: l(glow, other.glow),
      speck: l(speck, other.speck),
      markWash: l(markWash, other.markWash),
    );
  }
}
