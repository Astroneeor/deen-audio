import 'sync_remote.dart';

/// The signed-in account. Only the id and the email are kept.
class AccountUser {
  const AccountUser({required this.id, this.email});
  final String id;
  final String? email;
}

/// A failure the Account tile can show as is.
class AccountException implements Exception {
  const AccountException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Sign-in and account management against the sync server. Sign-in is by a
/// one-time code sent by email (no password, no browser redirect). The
/// production implementation is `SupabaseAccountGateway`.
abstract class AccountGateway {
  AccountUser? get currentUser;

  /// Emits the user after sign-in and null after sign-out or when the
  /// server ends the session.
  Stream<AccountUser?> get userChanges;

  /// Restores the session saved on this device, without the network.
  Future<AccountUser?> restore();

  /// Makes sure the access token is valid before a sync (refreshing it if
  /// needed). Throws [SyncNetworkException] if the server cannot be
  /// reached, [SyncAuthException] if the session is no longer valid.
  Future<void> ensureFreshSession();

  /// Emails a one-time sign-in code to [email] (creating the account on
  /// first use).
  Future<void> sendCode(String email);

  /// Signs in with the [code] from the email.
  Future<AccountUser> verifyCode(String email, String code);

  /// Ends the session on this device. Never needs the network.
  Future<void> signOut();

  /// Deletes the account and all of its data on the server, then signs out.
  Future<void> deleteAccount();

  /// Checks that the server is reachable and has the Deen Audio schema.
  Future<void> checkServer();

  Future<void> dispose();
}

/// What one configured server provides: sign-in and the sync endpoint.
class AccountBackend {
  const AccountBackend({required this.gateway, required this.remote});
  final AccountGateway gateway;
  final SyncRemote remote;
}
