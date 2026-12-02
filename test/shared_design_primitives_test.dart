import 'package:deen_audio/core/theme/app_theme.dart';
import 'package:deen_audio/core/theme/sakina_tokens.dart';
import 'package:deen_audio/features/settings/providers/appearance_providers.dart';
import 'package:deen_audio/shared/widgets/sakina_glow.dart';
import 'package:deen_audio/shared/widgets/sakina_label.dart';
import 'package:deen_audio/shared/widgets/star_specks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recording_settings_repository.dart';

Widget _app(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.layl,
  home: Scaffold(body: Center(child: child)),
);

List<Shadow> _shadows(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.shadows ?? const [];

void main() {
  group('glow', () {
    test('is a centred halo in the theme colour, none at strength 0', () {
      final s = sakinaGlow(SakinaTokens.layl, 1);
      expect(s, isNotEmpty);
      for (final sh in s) {
        expect(sh.offset, Offset.zero);
        expect(sh.blurRadius, greaterThan(0));
        expect(sh.color.r, SakinaTokens.layl.glow.r);
      }
      expect(sakinaGlow(SakinaTokens.night, 0), isEmpty);
    });

    testWidgets('SakinaGlowText fades in and out with active', (tester) async {
      Widget w(bool on) => _app(
        SakinaGlowText('ٱلرَّحِيمِ', style: const TextStyle(), active: on),
      );
      await tester.pumpWidget(w(false));
      expect(_shadows(tester, 'ٱلرَّحِيمِ'), isEmpty);
      await tester.pumpWidget(w(true));
      await tester.pump(SakinaShape.settle);
      expect(_shadows(tester, 'ٱلرَّحِيمِ'), isNotEmpty);
      await tester.pumpWidget(w(false));
      await tester.pump(SakinaShape.settle);
      expect(_shadows(tester, 'ٱلرَّحِيمِ'), isEmpty);
    });

    testWidgets('a lit SakinaGlowScope lights the text below it', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const SakinaGlowScope(
            lit: true,
            child: SakinaGlowText('x', style: TextStyle(), active: false),
          ),
        ),
      );
      await tester.pump(SakinaShape.settle);
      expect(_shadows(tester, 'x'), isNotEmpty);
    });
  });

  testWidgets('SakinaLabel sets tracked capitals and keeps the words for '
      'screen readers', (tester) async {
    await tester.pumpWidget(_app(const SakinaLabel('Mishari al-Afasy')));
    final t = tester.widget<Text>(find.text('MISHARI AL-AFASY'));
    expect(t.semanticsLabel, 'Mishari al-Afasy');
    expect(t.style?.letterSpacing, SakinaType.labelTracking);
    expect(t.style?.fontWeight, FontWeight.w700);
    expect(t.style?.color, SakinaTokens.layl.brassText);
  });

  group('star specks', () {
    test('the field is deterministic and very sparse', () {
      final a = speckField(3), b = speckField(3);
      expect(identical(a, b) || a.length == b.length, isTrue);
      for (var i = 0; i < a.length; i++) {
        expect(a[i].x, b[i].x);
        expect(a[i].y, b[i].y);
      }
      expect(speckField(4).first.x, isNot(a.first.x));
      // A 220×80 sidebar header gets only a handful.
      expect(speckCount(const Size(220, 80), 1), lessThanOrEqualTo(3));
    });

    testWidgets('paint in a RepaintBoundary, and are hidden when off', (
      tester,
    ) async {
      Widget w(bool on) => _app(
        SakinaTexture(
          specks: on,
          child: const SizedBox(
            width: 300,
            height: 200,
            child: StarSpecks(child: Text('body')),
          ),
        ),
      );
      await tester.pumpWidget(w(true));
      final specks = find.byKey(const ValueKey('star-specks'));
      expect(specks, findsOneWidget);
      expect(
        find.ancestor(of: specks, matching: find.byType(RepaintBoundary)),
        findsWidgets,
      );
      await tester.pumpWidget(w(false));
      expect(specks, findsNothing);
      expect(find.text('body'), findsOneWidget);
    });

    test('the setting defaults on and persists', () async {
      final repo = RecordingSettingsRepository();
      final n = StarSpecksNotifier(repo);
      await n.loaded;
      expect(n.state, isTrue);
      await n.set(false);
      expect(repo.values[starSpecksKey], false);
      final again = StarSpecksNotifier(repo);
      await again.loaded;
      expect(again.state, isFalse);
    });
  });
}
