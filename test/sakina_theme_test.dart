import 'package:deen_audio/core/theme/app_theme.dart';
import 'package:deen_audio/core/theme/sakina_tokens.dart';
import 'package:deen_audio/features/settings/providers/settings_providers.dart';
import 'package:deen_audio/features/settings/ui/theme_tile.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recording_settings_repository.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('Sakina tokens keep the contrast the design requires', () {
    for (final (name, t) in [
      ('night', SakinaTokens.night),
      ('manuscript', SakinaTokens.manuscript),
      ('layl', SakinaTokens.layl),
    ]) {
      test(name, () {
        expect(_contrast(t.text, t.bg), greaterThanOrEqualTo(10));
        expect(_contrast(t.textMuted, t.bg), greaterThanOrEqualTo(5.7));
        expect(_contrast(t.accentText, t.bg), greaterThanOrEqualTo(6.2));
        expect(_contrast(t.brassText, t.bg), greaterThanOrEqualTo(5.6));
        expect(_contrast(t.alertText, t.bg), greaterThanOrEqualTo(5.8));
        expect(_contrast(t.onAccent, t.accentFill), greaterThanOrEqualTo(5.5));
        // Text also has to hold on the card tone.
        expect(_contrast(t.text, t.surface), greaterThanOrEqualTo(8));
        expect(_contrast(t.textMuted, t.surface), greaterThanOrEqualTo(4.5));
      });
    }
  });

  test('themes carry the tokens, their brightness and the bundled fonts', () {
    expect(AppTheme.night.brightness, Brightness.dark);
    expect(AppTheme.manuscript.brightness, Brightness.light);
    expect(AppTheme.night.extension<SakinaTokens>(), SakinaTokens.night);
    expect(
      AppTheme.manuscript.extension<SakinaTokens>(),
      SakinaTokens.manuscript,
    );
    expect(AppTheme.layl.brightness, Brightness.dark);
    expect(AppTheme.layl.extension<SakinaTokens>(), SakinaTokens.layl);
    expect(AppTheme.layl.colorScheme.primary, SakinaTokens.layl.accentFill);
    expect(AppTheme.night.scaffoldBackgroundColor, SakinaTokens.night.bg);
    expect(
      AppTheme.manuscript.textTheme.labelLarge?.fontFamily,
      SakinaType.text,
    );
    expect(AppTheme.night.textTheme.titleLarge?.fontFamily, SakinaType.display);
  });

  group('theme choice setting', () {
    test('defaults to following the system and persists a choice', () async {
      final repo = RecordingSettingsRepository();
      final n = ThemeChoiceNotifier(repo);
      await n.loaded;
      expect(n.state, ThemeChoice.system);
      expect(n.state.mode, ThemeMode.system);

      await n.set(ThemeChoice.manuscript);
      expect(repo.values['appearance.theme'], 'manuscript');

      final again = ThemeChoiceNotifier(repo);
      await again.loaded;
      expect(again.state, ThemeChoice.manuscript);
      expect(again.state.mode, ThemeMode.light);
    });

    test('layl is a dark choice that persists', () async {
      final repo = RecordingSettingsRepository();
      final n = ThemeChoiceNotifier(repo);
      await n.loaded;
      await n.set(ThemeChoice.layl);
      expect(repo.values['appearance.theme'], 'layl');
      expect(ThemeChoice.fromId('layl'), ThemeChoice.layl);
      expect(ThemeChoice.layl.mode, ThemeMode.dark);
      expect(ThemeChoice.layl.label, 'Layl');
    });

    test(
      'an unknown stored value falls back to following the system',
      () async {
        final repo = RecordingSettingsRepository()
          ..values['appearance.theme'] = 'sepia';
        final n = ThemeChoiceNotifier(repo);
        await n.loaded;
        expect(n.state, ThemeChoice.system);
      },
    );

    testWidgets('the settings tile saves the chosen theme', (tester) async {
      final repo = RecordingSettingsRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.manuscript,
            home: const Scaffold(body: ThemeChoiceTile()),
          ),
        ),
      );
      await tester.tap(find.text('Night'));
      await tester.pump();
      expect(repo.writes.last, ('appearance.theme', 'night'));
    });
  });
}
