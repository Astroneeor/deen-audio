import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../database/connection/private_files.dart';
import '../../database/device_settings_repository.dart';
import '../account_gateway.dart';
import '../sync_remote.dart';
import 'supabase_errors.dart';
import 'supabase_sync_remote.dart';

/// Sign-in with an emailed one-time code against the self-hosted Supabase
/// (GoTrue). The session (access + refresh token) is kept in
/// device_settings under [sessionKey], so it survives restarts without
/// shared_preferences or the `Supabase.initialize` singleton.
///
/// That is the plain SQLite file: [protectStorage] makes it owner-only
/// (Linux, macOS) before a session is written or restored. What that does
/// and does not cover: docs/sync-readiness.md, "Where the session is kept".
class SupabaseAccountGateway implements AccountGateway {
  SupabaseAccountGateway(this._client, this._device,
      {Future<void> Function() protectStorage = restrictAppDatabaseFiles})
      : _protectStorage = protectStorage {
    _sub = _client.auth.onAuthStateChange.listen(_onAuthChange,
        onError: (Object _) {}); // refresh failures surface on next sync
  }

  static const sessionKey = 'sync.session';

  final SupabaseClient _client;
  final DeviceSettingsRepository _device;
  final Future<void> Function() _protectStorage;
  late final StreamSubscription<AuthState> _sub;
  final _users = StreamController<AccountUser?>.broadcast();

  static AccountUser? _user(User? u) =>
      u == null ? null : AccountUser(id: u.id, email: u.email);

  Future<void> _onAuthChange(AuthState s) async {
    switch (s.event) {
      case AuthChangeEvent.signedIn:
      case AuthChangeEvent.tokenRefreshed:
      case AuthChangeEvent.userUpdated:
        final session = s.session;
        if (session != null) {
          await _protectStorage();
          await _device.write(sessionKey, jsonEncode(session.toJson()));
        }
        _users.add(_user(session?.user));
      case AuthChangeEvent.signedOut:
        await _device.remove(sessionKey);
        _users.add(null);
      default:
        break;
    }
  }

  @override
  AccountUser? get currentUser => _user(_client.auth.currentUser);

  @override
  Stream<AccountUser?> get userChanges => _users.stream;

  @override
  Future<AccountUser?> restore() async {
    final saved = await _device.read(sessionKey);
    if (saved == null || saved.isEmpty) return null;
    await _protectStorage(); // sessions saved before this check existed
    try {
      await _client.auth.setInitialSession(saved);
    } catch (_) {
      await _device.remove(sessionKey);
      return null;
    }
    return currentUser;
  }

  @override
  Future<void> ensureFreshSession() async {
    final session = _client.auth.currentSession;
    if (session == null) throw const SyncAuthException('Not signed in');
    if (!session.isExpired) return;
    try {
      await _client.auth.refreshSession();
    } catch (e, st) {
      throwSyncError(e, st, 'auth');
    }
  }

  @override
  Future<void> sendCode(String email) async {
    try {
      await _client.auth.signInWithOtp(email: email.trim());
    } catch (e) {
      throw accountError(e);
    }
  }

  @override
  Future<AccountUser> verifyCode(String email, String code) async {
    try {
      final res = await _client.auth.verifyOTP(
          email: email.trim(), token: code.trim(), type: OtpType.email);
      final user = _user(res.user ?? res.session?.user);
      if (user == null) throw const AccountException('Sign-in failed.');
      return user;
    } on AccountException {
      rethrow;
    } catch (e) {
      throw accountError(e);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      // Local scope: ends this device's session only; a failure to tell the
      // server (offline) still signs out here.
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {}
    await _device.remove(sessionKey);
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await ensureFreshSession();
      await _client.rpc('delete_my_account');
    } catch (e) {
      throw accountError(e);
    }
    await signOut();
  }

  @override
  Future<void> checkServer() async {
    try {
      await _client.from('server_info').select('schema_version').single();
    } catch (e) {
      throw accountError(e);
    }
  }

  @override
  Future<void> dispose() async {
    await _sub.cancel();
    await _users.close();
    await _client.dispose();
  }
}

/// Builds the client for a configured server. Implicit flow: the emailed
/// code is verified directly, so no PKCE verifier has to be stored.
AccountBackend supabaseBackend(
  String url,
  String anonKey,
  DeviceSettingsRepository device,
) {
  final client = SupabaseClient(
    url,
    anonKey,
    authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
  );
  return AccountBackend(
    gateway: SupabaseAccountGateway(client, device),
    remote: SupabaseSyncRemote(client),
  );
}
