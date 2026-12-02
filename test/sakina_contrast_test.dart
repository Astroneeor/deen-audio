// WCAG 2.2 AA contrast for every Sakina theme: 4.5:1 for text (1.4.3) and
// 3:1 for the focus ring against every ground it can sit on (1.4.11).
import 'package:deen_audio/core/theme/sakina_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final (name, t) in [
    ('night', SakinaTokens.night),
    ('manuscript', SakinaTokens.manuscript),
    ('layl', SakinaTokens.layl),
  ]) {
    group('$name meets WCAG AA', () {
      final grounds = {
        'bg': t.bg,
        'surface': t.surface,
        'raised': t.raised,
        'markWash': Color.alphaBlend(t.markWash, t.bg),
      };
      final texts = {
        'text': t.text,
        'textMuted': t.textMuted,
        'accentText': t.accentText,
        'brassText': t.brassText,
        'nowMark': t.nowMark,
        'alertText': t.alertText,
      };
      for (final g in grounds.entries) {
        for (final x in texts.entries) {
          test('${x.key} on ${g.key} >= 4.5', () {
            expect(contrast(x.value, g.value), greaterThanOrEqualTo(4.5));
          });
        }
        test('focus ring on ${g.key} >= 3', () {
          expect(contrast(t.focusRing, g.value), greaterThanOrEqualTo(3));
        });
      }
      test('onAccent on accentFill >= 4.5', () {
        expect(contrast(t.onAccent, t.accentFill), greaterThanOrEqualTo(4.5));
      });
      test('body text is comfortably above the minimum (>= 10)', () {
        expect(contrast(t.text, t.bg), greaterThanOrEqualTo(10));
      });
    });
  }
}
