import 'package:deen_audio/core/sync/sync_service.dart';
import 'package:deen_audio/core/theme/app_theme.dart';
import 'package:deen_audio/features/account/data/account_state.dart';
import 'package:deen_audio/features/account/providers/account_providers.dart';
import 'package:deen_audio/features/account/ui/account_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/preview_account.dart';

/// Records the actions the tile asks for and moves through the phases.
class _Recording extends PreviewAccountController {
  _Recording(super.preview);
  final calls = <String>[];

  @override
  Future<void> sendCode(String email) async {
    calls.add('send $email');
    state = state.copyWith(phase: AccountPhase.codeSent, email: () => email);
  }

  @override
  Future<void> verifyCode(String code) async {
    calls.add('verify $code');
    state = state.copyWith(phase: AccountPhase.signedIn);
  }

  @override
  Future<void> saveServer(String url, String anonKey,
      {bool lanConfirmed = false}) async {
    calls.add('server $url lan=$lanConfirmed');
  }

  @override
  Future<void> syncNow() async => calls.add('sync');

  @override
  Future<void> deleteAccount() async => calls.add('delete');
}

void main() {
  late _Recording ctrl;

  Future<void> pump(WidgetTester tester, AccountState s,
      {SyncServerConfig? builtIn}) async {
    ctrl = _Recording(s);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        if (builtIn != null)
          builtInSyncServerProvider.overrideWithValue(builtIn),
        accountControllerProvider.overrideWith((ref) => ctrl),
        accountClockProvider
            .overrideWithValue(() => DateTime.utc(2026, 12, 1, 12)),
      ],
      child: MaterialApp(
        theme: AppTheme.night,
        home: const Scaffold(body: AccountTile()),
      ),
    ));
    await tester.pump();
  }

  testWidgets('sign in with an emailed code', (tester) async {
    await pump(tester, const AccountState(
        phase: AccountPhase.signedOut, serverUrl: 'https://s.example.org'));
    expect(find.textContaining('s.example.org'), findsOneWidget);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('email')), 'a@b.org');
    await tester.tap(find.text('Email me a code'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your code'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('code')), '12ab34 56');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(ctrl.calls, ['send a@b.org', 'verify 123456']);
    expect(find.byType(AlertDialog), findsNothing, reason: 'closes');
  });

  testWidgets('signed in: status, sync now, delete asks first',
      (tester) async {
    await pump(tester, AccountState(
      phase: AccountPhase.signedIn,
      email: 'a@b.org',
      syncStatus: SyncStatus.idle,
      lastSyncedAt: DateTime.utc(2026, 12, 1, 11, 50),
    ));
    expect(find.text('a@b.org'), findsOneWidget);
    expect(find.text('Last synced 10 min ago'), findsOneWidget);

    await tester.tap(find.text('Sync now'));
    expect(ctrl.calls, ['sync']);

    await tester.tap(find.byTooltip('Account options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(ctrl.calls, ['sync']);

    await tester.tap(find.byTooltip('Account options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(ctrl.calls, ['sync', 'delete']);
  });

  testWidgets(
      'with a server built in, a normal user sees only Sign in: email, '
      'then a code', (tester) async {
    await pump(
      tester,
      const AccountState(
          phase: AccountPhase.signedOut, serverUrl: 'https://sync.deen.app/'),
      builtIn: const SyncServerConfig(
          url: 'https://sync.deen.app', anonKey: 'public-key'),
    );
    expect(find.text('Sign in'), findsOneWidget);
    // No server address, no key, no infrastructure words.
    expect(find.textContaining('sync.deen.app'), findsNothing);
    expect(find.text('Server'), findsNothing);
    expect(find.textContaining('Supabase'), findsNothing);
    expect(find.text('Set up server'), findsNothing);
    expect(find.text('Change server'), findsNothing);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('email')), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Server address'), findsNothing);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // The server fields are still reachable, under the disclosure.
    await tester.tap(find.text('Advanced: use my own server'));
    await tester.pump();
    await tester.tap(find.text('Set up server'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Server address'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Anon key'), findsOneWidget);
    expect(find.textContaining('README'), findsNothing);
  });

  testWidgets('a server of the user\'s own is named, and can be changed',
      (tester) async {
    await pump(
      tester,
      const AccountState(
          phase: AccountPhase.signedOut, serverUrl: 'https://mine.example.org'),
      builtIn: const SyncServerConfig(
          url: 'https://sync.deen.app', anonKey: 'public-key'),
    );
    expect(find.textContaining('mine.example.org'), findsOneWidget);
    await tester.tap(find.text('Advanced: use my own server'));
    await tester.pump();
    expect(find.text('Change server'), findsOneWidget);
  });

  testWidgets('without a server, setup is under Advanced, nothing else',
      (tester) async {
    await pump(tester, const AccountState(phase: AccountPhase.noServer));
    expect(find.text('Sign in'), findsNothing);
    expect(find.text('Set up server'), findsNothing);
    await tester.tap(find.text('Advanced: use my own server'));
    await tester.pump();
    await tester.tap(find.text('Set up server'));
    await tester.pumpAndSettle();
    expect(find.text('Sync server'), findsOneWidget);
    expect(find.text('Check and save'), findsOneWidget);
  });

  testWidgets('an http address on the home network asks for confirmation',
      (tester) async {
    await pump(tester, const AccountState(phase: AccountPhase.noServer));
    await tester.tap(find.text('Advanced: use my own server'));
    await tester.pump();
    await tester.tap(find.text('Set up server'));
    await tester.pumpAndSettle();
    const confirm = ValueKey('lan-confirm');
    final address = find.widgetWithText(TextField, 'Server address');

    await tester.enterText(address, 'https://sync.example.org');
    await tester.pump();
    expect(find.byKey(confirm), findsNothing);
    await tester.enterText(address, 'http://sync.example.org');
    await tester.pump();
    expect(find.byKey(confirm), findsNothing,
        reason: 'a public http address cannot be confirmed, only refused');

    await tester.enterText(address, 'http://192.168.1.5:8000');
    await tester.pump();
    expect(find.byKey(confirm), findsOneWidget);
    expect(find.textContaining('not encrypted'), findsOneWidget);
    await tester.tap(find.byKey(confirm));
    await tester.pump();

    // Another address needs its own confirmation.
    await tester.enterText(address, 'http://192.168.1.6:8000');
    await tester.pump();
    await tester.tap(find.text('Check and save'));
    await tester.pumpAndSettle();
    expect(ctrl.calls, ['server http://192.168.1.6:8000 lan=false']);
  });
}
