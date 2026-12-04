// The screen shown instead of the app when the database cannot be opened.
import 'package:deen_audio/app/startup_error_app.dart';
import 'package:deen_audio/core/theme/sakina_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the error and where the database lives', (tester) async {
    await tester.pumpWidget(const StartupErrorApp(
      error: 'SqliteException(14): unable to open database file',
      databasePath: '/home/u/.local/share/deen_audio/deen_audio.sqlite',
    ));

    expect(find.text("Deen Audio couldn't start"), findsOneWidget);
    expect(find.textContaining('unable to open database file'), findsOneWidget);
    expect(
      find.textContaining('/home/u/.local/share/deen_audio/deen_audio.sqlite'),
      findsOneWidget,
    );
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    // The test platform is light, so the app follows it to manuscript.
    expect(scaffold.backgroundColor, SakinaTokens.manuscript.bg);
    expect(tester.takeException(), isNull);
  });

  testWidgets('follows a dark system theme', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const StartupErrorApp(error: 'boom'));
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, SakinaTokens.night.bg);
  });

  testWidgets('without a known path it still explains the problem',
      (tester) async {
    await tester.pumpWidget(const StartupErrorApp(error: 'boom'));

    expect(find.textContaining('boom'), findsOneWidget);
    expect(find.textContaining('deen_audio.sqlite'), findsOneWidget);
  });

  testWidgets('says where the diagnostic log is', (tester) async {
    await tester.pumpWidget(const StartupErrorApp(
      error: 'boom',
      logFolder: '/home/u/.local/share/dev.neeorlab.deen_audio/logs',
    ));

    expect(
      find.textContaining('/home/u/.local/share/dev.neeorlab.deen_audio/logs'),
      findsOneWidget,
    );
    expect(find.textContaining('deen_audio.log'), findsOneWidget);
  });

  testWidgets('says nothing about a log when none is written', (tester) async {
    await tester.pumpWidget(const StartupErrorApp(error: 'boom'));
    expect(find.textContaining('deen_audio.log'), findsNothing);
  });
}
