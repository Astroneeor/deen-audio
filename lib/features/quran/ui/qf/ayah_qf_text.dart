import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/ayah.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/sakina_tokens.dart';
import '../../../../shared/layout/compact_layout.dart';
import '../../../../shared/widgets/sakina_glow.dart';
import '../../data/qf/qf_html.dart';
import '../../providers/qf_reader_providers.dart';

/// An ayah's Arabic text (rtl, Amiri Quran, never altered). With a
/// word-by-word set on and one gloss per word, hovering a word (tapping
/// it, on a phone) shows its gloss; otherwise it is plain text. It glows (the Sakina halo) while
/// [glowing] or inside a lit [SakinaGlowScope] (an ayah reached from search).
class AyahArabicText extends ConsumerWidget {
  const AyahArabicText({
    super.key,
    required this.ayah,
    required this.fontSize,
    this.glowing = false,
  });

  final Ayah ayah;
  final double fontSize;

  /// Whether the ayah is being recited.
  final bool glowing;

  /// Splits [text] into words and the spaces between them; a token with no
  /// Arabic letter (a pause mark) is not a word. Joined, the parts are
  /// exactly [text].
  static List<(String, bool)> tokens(String text) => [
    for (final m in RegExp(r'\s+|\S+').allMatches(text))
      (m[0]!, RegExp(r'[ء-يٱ-ۓ]').hasMatch(m[0]!)),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lit = glowing || SakinaGlowScope.litOf(context);
    // The halo fades in and out; shadows never change layout.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: lit ? 1 : 0),
      duration: SakinaShape.settle,
      curve: SakinaShape.ease,
      builder: (context, glow, _) => _text(context, ref, glow),
    );
  }

  Widget _text(BuildContext context, WidgetRef ref, double glow) {
    final style = TextStyle(
      fontFamily: AppFonts.quranText,
      fontSize: fontSize,
      height: 1.9,
      color: context.sk.text,
      shadows: sakinaGlow(context.sk, glow),
    );
    final glosses = ref
        .watch(surahWordsProvider(ayah.surahNumber))
        .valueOrNull?[ayah.ayahNumber];
    final parts = tokens(ayah.arabicText);
    final words = parts.where((p) => p.$2).length;
    final hover = glosses != null && glosses.length == words;
    var i = 0;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: hover
          ? Text.rich(
              TextSpan(
                style: style,
                children: [
                  for (final (text, isWord) in parts)
                    if (isWord)
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: Tooltip(
                          message: qfPlainText(glosses[i++]),
                          waitDuration: const Duration(milliseconds: 150),
                          // A phone has no pointer to hover with.
                          triggerMode: context.isCompact
                              ? TooltipTriggerMode.tap
                              : null,
                          child: Text(text, style: style),
                        ),
                      )
                    else
                      TextSpan(text: text),
                ],
              ),
              textAlign: TextAlign.right,
            )
          : Text(ayah.arabicText, textAlign: TextAlign.right, style: style),
    );
  }
}

/// The translation under an ayah: the chosen Quran.com download when there
/// is one, else the bundled Saheeh International. Nothing when neither has
/// this ayah.
class AyahTranslationText extends ConsumerWidget {
  const AyahTranslationText({super.key, required this.ayah});

  final Ayah ayah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloaded = ref.watch(surahTranslationProvider(ayah.surahNumber));
    final raw = switch (downloaded) {
      AsyncData(:final value?) => value[ayah.ayahNumber],
      AsyncLoading() when ref.watch(activeTranslationProvider) != null => null,
      _ => ayah.translation,
    };
    if (raw == null || raw.isEmpty) return const SizedBox.shrink();
    final text = downloaded.valueOrNull == null ? raw : qfPlainText(raw);
    final rtl = startsArabic(text);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(
        text,
        textDirection: rtl ? TextDirection.rtl : null,
        style: TextStyle(
          fontSize: rtl ? 16 : 13,
          height: 1.6,
          fontFamily: rtl ? SakinaType.arabic : null,
          color: context.sk.textMuted,
          fontStyle: rtl ? null : FontStyle.italic,
        ),
      ),
    );
  }
}
