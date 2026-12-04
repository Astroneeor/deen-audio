import 'package:flutter/material.dart';

import 'sakina_tokens.dart';

/// Material themes built from the Sakina tokens.
class AppTheme {
  AppTheme._();

  /// Night: the dark theme.
  static ThemeData get night => _build(SakinaTokens.night);

  /// Manuscript: the light theme.
  static ThemeData get manuscript => _build(SakinaTokens.manuscript);

  /// Layl: the night-sky dark theme (slate-navy, saffron accent).
  static ThemeData get layl => _build(SakinaTokens.layl);

  static ThemeData _build(SakinaTokens t) {
    final dark = t.isDark;
    final scheme = ColorScheme(
      brightness: t.brightness,
      primary: t.accentFill,
      onPrimary: t.onAccent,
      secondary: t.brassText,
      onSecondary: t.bg,
      error: t.alertText,
      onError: t.bg,
      surface: t.bg,
      onSurface: t.text,
      onSurfaceVariant: t.textMuted,
      surfaceContainerLowest: t.bg,
      surfaceContainerLow: t.surface,
      surfaceContainer: t.surface,
      surfaceContainerHigh: t.raised,
      surfaceContainerHighest: t.raised,
      outline: t.rule,
      outlineVariant: t.rule,
    );
    TextStyle sans(double size, Color c, {FontWeight? w, double? ls}) =>
        TextStyle(
          fontFamily: SakinaType.text,
          fontFamilyFallback: SakinaType.fallback,
          fontSize: size,
          color: c,
          fontWeight: w,
          letterSpacing: ls,
          height: 1.45,
        );
    TextStyle serif(double size, {FontWeight w = FontWeight.w400}) => TextStyle(
      fontFamily: SakinaType.display,
      fontFamilyFallback: SakinaType.fallback,
      fontSize: size,
      color: t.text,
      fontWeight: w,
      height: size >= SakinaType.xl ? 1.12 : 1.2,
      letterSpacing: size >= SakinaType.xl ? -0.3 : 0,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: t.brightness,
      colorScheme: scheme,
      fontFamily: SakinaType.text,
      fontFamilyFallback: SakinaType.fallback,
      scaffoldBackgroundColor: t.bg,
      canvasColor: t.bg,
      // Default dividers are the quiet hairline; structural borders (cards,
      // inputs, panel edges) keep the stronger rule.
      dividerColor: t.ruleSoft,
      extensions: [t],
      dividerTheme: DividerThemeData(color: t.ruleSoft, thickness: 1, space: 1),
      textTheme: ThemeData(brightness: t.brightness).textTheme
          .apply(
            fontFamily: SakinaType.text,
            fontFamilyFallback: SakinaType.fallback,
            bodyColor: t.text,
            displayColor: t.text,
          )
          .copyWith(
            displayLarge: serif(SakinaType.xxl),
            headlineMedium: serif(SakinaType.xl),
            titleLarge: serif(SakinaType.lg),
            titleMedium: sans(SakinaType.md, t.text, w: FontWeight.w600),
            bodyLarge: sans(SakinaType.md, t.text),
            bodyMedium: sans(SakinaType.sm, t.textMuted),
            labelSmall: sans(SakinaType.xs, t.textMuted, ls: 0.5),
          ),
      iconTheme: IconThemeData(color: t.textMuted, size: 20),
      listTileTheme: ListTileThemeData(
        tileColor: Colors.transparent,
        selectedTileColor: t.raised,
        textColor: t.text,
        iconColor: t.textMuted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(t.rule),
        thickness: const WidgetStatePropertyAll(4),
        radius: const Radius.circular(2),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: t.accentText,
        inactiveTrackColor: t.rule,
        thumbColor: t.accentText,
        overlayColor: t.accentText.withValues(alpha: 0.14),
        trackHeight: 2,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: t.accentFill,
          foregroundColor: t.onAccent,
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: SakinaShape.radius),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.accentText,
          shape: const RoundedRectangleBorder(borderRadius: SakinaShape.radius),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.text,
          side: BorderSide(color: t.rule),
          shape: const RoundedRectangleBorder(borderRadius: SakinaShape.radius),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: SakinaShape.radius,
          side: BorderSide(color: t.rule),
        ),
        titleTextStyle: serif(SakinaType.lg),
        contentTextStyle: sans(SakinaType.sm, t.textMuted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        modalBackgroundColor: t.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: t.raised,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: SakinaShape.radius,
          side: BorderSide(color: t.rule),
        ),
        textStyle: sans(SakinaType.sm, t.text),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.raised,
        contentTextStyle: sans(SakinaType.sm, t.text),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: SakinaShape.radius,
          side: BorderSide(color: t.rule),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: t.raised,
          border: Border.all(color: t.rule),
          borderRadius: SakinaShape.radius,
        ),
        textStyle: sans(SakinaType.xs, t.text),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.raised,
        labelStyle: sans(SakinaType.sm, t.textMuted),
        border: OutlineInputBorder(
          borderRadius: SakinaShape.radius,
          borderSide: BorderSide(color: t.rule),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: SakinaShape.radius,
          borderSide: BorderSide(color: t.rule),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: SakinaShape.radius,
          borderSide: BorderSide(color: t.focusRing, width: 2),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.accentText,
        linearTrackColor: t.rule,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(dark ? t.text : t.onAccent),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.accentFill : t.rule,
        ),
      ),
      focusColor: t.focusRing.withValues(alpha: 0.2),
      hoverColor: t.raised,
      splashFactory: NoSplash.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
