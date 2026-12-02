import 'dart:async';

import 'package:deen_audio/core/sync/account_gateway.dart';

/// Email-code sign-in without a server. The code is always '123456'.
class FakeAccountGateway implements AccountGateway {
  FakeAccountGateway({this.saved});

  /// The session "saved on this device" that [restore] brings back.
  AccountUser? saved;
  bool serverOk = true;
  bool deleted = false;
  final sentTo = <String>[];
  final _users = StreamController<AccountUser?>.broadcast();
  AccountUser? _current;

  @override
  AccountUser? get currentUser => _current;

  @override
  Stream<AccountUser?> get userChanges => _users.stream;

  /// Simulates the server ending the session.
  void expire() {
    _current = null;
    _users.add(null);
  }

  @override
  Future<AccountUser?> restore() async => _current = saved;

  @override
  Future<void> ensureFreshSession() async {}

  @override
  Future<void> sendCode(String email) async => sentTo.add(email);

  @override
  Future<AccountUser> verifyCode(String email, String code) async {
    if (code != '123456') {
      throw const AccountException('That code is wrong or has expired.');
    }
    final u = AccountUser(id: 'user-alice', email: email);
    _current = u;
    saved = u;
    _users.add(u);
    return u;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    saved = null;
    _users.add(null);
  }

  @override
  Future<void> deleteAccount() async {
    deleted = true;
    await signOut();
  }

  @override
  Future<void> checkServer() async {
    if (!serverOk) {
      throw const AccountException('Could not reach your sync server.');
    }
  }

  @override
  Future<void> dispose() async {}
}
