import 'package:flutter/foundation.dart';

import '../../../core/database/device_settings_repository.dart';
import '../../../core/sync/sync_service.dart';
import 'server_url_policy.dart';

/// Where the account flow is.
/// * loading: reading the saved server and session.
/// * noServer: no sync server set (sync is off; the app works as before).
/// * signedOut: server set, nobody signed in.
/// * codeSent: a sign-in code was emailed to [AccountState.email].
/// * signedIn: syncing as [AccountState.email].
enum AccountPhase { loading, noServer, signedOut, codeSent, signedIn }

/// What the Account tile shows.
@immutable
class AccountState {
  const AccountState({
    this.phase = AccountPhase.loading,
    this.serverUrl = '',
    this.email,
    this.syncStatus = SyncStatus.disabled,
    this.lastSyncedAt,
    this.busy = false,
    this.error,
    this.notice,
  });

  final AccountPhase phase;
  final String serverUrl;
  final String? email;
  final SyncStatus syncStatus;
  final DateTime? lastSyncedAt;

  /// A request (send code, verify, delete…) is in flight.
  final bool busy;

  /// Why the last action failed, in words for the user.
  final String? error;

  /// Something the user should know that is not a failure (session ended,
  /// account deleted).
  final String? notice;

  AccountState copyWith({
    AccountPhase? phase,
    String? serverUrl,
    String? Function()? email,
    SyncStatus? syncStatus,
    DateTime? Function()? lastSyncedAt,
    bool? busy,
    String? Function()? error,
    String? Function()? notice,
  }) =>
      AccountState(
        phase: phase ?? this.phase,
        serverUrl: serverUrl ?? this.serverUrl,
        email: email != null ? email() : this.email,
        syncStatus: syncStatus ?? this.syncStatus,
        lastSyncedAt: lastSyncedAt != null ? lastSyncedAt() : this.lastSyncedAt,
        busy: busy ?? this.busy,
        error: error != null ? error() : this.error,
        notice: notice != null ? notice() : this.notice,
      );
}

/// The self-hosted server to sync with. The anon key is public by design
/// (row-level security protects the data); neither value is in the repo.
@immutable
class SyncServerConfig {
  const SyncServerConfig({required this.url, required this.anonKey});

  /// Build-time defaults: `--dart-define=DEEN_SYNC_URL=https://…` and
  /// `--dart-define=DEEN_SYNC_ANON_KEY=…`. Settings can override them.
  static const defaults = SyncServerConfig(
    url: String.fromEnvironment('DEEN_SYNC_URL'),
    anonKey: String.fromEnvironment('DEEN_SYNC_ANON_KEY'),
  );

  static const urlKey = 'sync.server.url';
  static const anonKeyKey = 'sync.server.anonKey';

  /// Holds the http:// private-network address the user confirmed as a
  /// server on their own network; the confirmation is for that address only.
  static const lanConfirmedKey = 'sync.server.lanConfirmed';

  final String url;
  final String anonKey;

  bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

  /// The saved server (Settings), falling back to the build-time defaults.
  static Future<SyncServerConfig> load(DeviceSettingsRepository device) async {
    final url = await device.read(urlKey);
    final key = await device.read(anonKeyKey);
    return SyncServerConfig(
      url: url == null || url.isEmpty ? defaults.url : url,
      anonKey: key == null || key.isEmpty ? defaults.anonKey : key,
    );
  }

  /// Null if the app may connect to this server, otherwise why not. Checked
  /// on every start as well as on save, so an address saved by an older
  /// version (or built in) is held to the same rule.
  Future<String?> transportProblem(DeviceSettingsRepository device) async =>
      validateUrl(url,
          lanConfirmed: await device.read(lanConfirmedKey) == url);

  /// Null if [url] is an address the app may use, otherwise why not:
  /// https, or http to this computer, or http to a private-network address
  /// the user confirmed ([lanConfirmed]). See [classifyServerUrl].
  static String? validateUrl(String url, {bool lanConfirmed = false}) =>
      serverUrlProblem(url, lanConfirmed: lanConfirmed);

  /// [url] without trailing slashes.
  static String normalise(String url) =>
      url.trim().replaceAll(RegExp(r'/+$'), '');
}
