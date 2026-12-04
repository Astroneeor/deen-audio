import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/device_settings_repository.dart';
import '../../../core/sync/account_gateway.dart';
import '../../../core/sync/auth_session.dart';
import '../../../core/sync/supabase_sync_service.dart';
import '../../../core/sync/sync_remote.dart';
import '../../../core/sync/sync_scheduler.dart';
import '../../../core/sync/sync_service.dart';
import 'account_state.dart';

typedef BackendFactory = AccountBackend Function(SyncServerConfig config);
typedef ServiceFactory = SupabaseSyncService Function(SyncRemote remote);

/// Optional account + sync. Signing in is never required: without a server
/// or an account the app works exactly as before. Holds the backend for the
/// configured server, the sync service and its scheduler.
class AccountController extends StateNotifier<AccountState> {
  AccountController({
    required DeviceSettingsRepository device,
    required AuthSession session,
    required BackendFactory backendFactory,
    required ServiceFactory serviceFactory,
    required Stream<void> localChanges,
  })  : _device = device,
        _session = session,
        _backendFactory = backendFactory,
        _serviceFactory = serviceFactory,
        _localChanges = localChanges,
        super(const AccountState()) {
    loaded = _load().catchError((Object e) {
      debugPrint('Account: could not load: $e');
      if (mounted) state = state.copyWith(phase: AccountPhase.noServer);
    });
  }

  static const emailKey = 'sync.account.email';

  /// Shown once after signing in on a device that holds another account's
  /// data (see `SupabaseSyncService.attachAccount`).
  static const otherAccountNotice =
      'This device also holds bookmarks, playlists or settings saved under '
      'another account. They stay on this device and are not uploaded to '
      'this account.';

  final DeviceSettingsRepository _device;
  final AuthSession _session;
  final BackendFactory _backendFactory;
  final ServiceFactory _serviceFactory;
  final Stream<void> _localChanges;

  AccountBackend? _backend;
  SupabaseSyncService? _service;
  SyncScheduler? _scheduler;
  StreamSubscription<SyncStatus>? _statusSub;
  StreamSubscription<AccountUser?>? _userSub;

  /// Completes once the saved server and session have been read.
  late final Future<void> loaded;

  Future<void> _load() async {
    final config = await SyncServerConfig.load(_device);
    if (!config.isConfigured) {
      state = state.copyWith(phase: AccountPhase.noServer, serverUrl: '');
      return;
    }
    // Never talk to a saved or built-in address that is not protected.
    if (await config.transportProblem(_device) != null) {
      state = state.copyWith(
          phase: AccountPhase.noServer,
          serverUrl: config.url,
          notice: () => 'Sync is off: the saved server address is not '
              'encrypted (http). Set up the server again to go on.');
      return;
    }
    await _connect(config);
    final user = await _backend!.gateway.restore();
    if (user != null) {
      await _signedIn(user);
    } else {
      _setUser(null);
      state = state.copyWith(phase: AccountPhase.signedOut);
    }
  }

  Future<void> _connect(SyncServerConfig config) async {
    await _teardown();
    final backend = _backendFactory(config);
    _backend = backend;
    _service = _serviceFactory(backend.remote);
    _statusSub = _service!.status.listen(_onStatus);
    _userSub = backend.gateway.userChanges.listen((u) {
      // Not while signing out or deleting (busy): those end it themselves.
      if (u == null && state.phase == AccountPhase.signedIn && !state.busy) {
        unawaited(_endSession('Your session ended. Sign in again to keep '
            'syncing; your data on this device is kept.'));
      }
    });
    state = state.copyWith(serverUrl: config.url);
  }

  Future<void> _onStatus(SyncStatus s) async {
    if (!mounted) return;
    final last = await _service?.cursors.lastSyncedAt();
    if (!mounted) return;
    state = state.copyWith(syncStatus: s, lastSyncedAt: () => last);
  }

  void _setUser(String? id) {
    final s = _session;
    if (s is AccountAuthSession) s.userId = id;
  }

  Future<void> _signedIn(AccountUser user) async {
    _setUser(user.id);
    if (user.email != null) await _device.write(emailKey, user.email!);
    final service = _service!;
    final othersRows = await service.attachAccount(user.id);
    state = state.copyWith(
      phase: AccountPhase.signedIn,
      email: () => user.email ?? state.email,
      syncStatus: SyncStatus.idle,
      lastSyncedAt: () => null,
      error: () => null,
      notice: () => othersRows == 0 ? null : otherAccountNotice,
    );
    await _onStatus(service.currentStatus);
    _scheduler = SyncScheduler(
      sync: () async {
        await _backend!.gateway.ensureFreshSession();
        await service.sync();
      },
      push: service.push,
      localChanges: _localChanges,
      onError: _onSyncError,
    )..start();
  }

  void _onSyncError(Object e) {
    debugPrint('Sync failed: $e');
    if (e is SyncAuthException) {
      unawaited(_endSession('Your session ended. Sign in again to keep '
          'syncing; your data on this device is kept.'));
    }
  }

  /// Signed out locally (button, expiry or deletion). Data stays.
  Future<void> _endSession(String? notice) async {
    _scheduler?.stop();
    _scheduler = null;
    _setUser(null);
    state = state.copyWith(
      phase: AccountPhase.signedOut,
      syncStatus: SyncStatus.disabled,
      notice: () => notice,
    );
    await _backend?.gateway.signOut();
  }

  Future<void> _busy(Future<void> Function() action) async {
    state = state.copyWith(busy: true, error: () => null, notice: () => null);
    try {
      await action();
      if (mounted) state = state.copyWith(busy: false);
    } catch (e) {
      if (mounted) state = state.copyWith(busy: false, error: () => '$e');
    }
  }

  // ── Actions (called by the Account tile) ───────────────────────────────────

  /// Checks [url] + [anonKey] against the server, then saves them. Signs out
  /// of the previous server first. [lanConfirmed]: the user said an http://
  /// private-network address is a server on their own network.
  Future<void> saveServer(String url, String anonKey,
          {bool lanConfirmed = false}) =>
      _busy(() async {
        final problem =
            SyncServerConfig.validateUrl(url, lanConfirmed: lanConfirmed);
        if (problem != null) throw AccountException(problem);
        if (anonKey.trim().isEmpty) {
          throw const AccountException('Paste the anon key of your server.');
        }
        final config = SyncServerConfig(
            url: SyncServerConfig.normalise(url), anonKey: anonKey.trim());
        final probe = _backendFactory(config);
        try {
          await probe.gateway.checkServer();
        } finally {
          await probe.gateway.dispose();
        }
        if (state.phase == AccountPhase.signedIn) await _endSession(null);
        await _device.write(SyncServerConfig.urlKey, config.url);
        await _device.write(SyncServerConfig.anonKeyKey, config.anonKey);
        await _device.write(
            SyncServerConfig.lanConfirmedKey, lanConfirmed ? config.url : '');
        await _connect(config);
        state = state.copyWith(phase: AccountPhase.signedOut);
      });

  Future<void> sendCode(String email) => _busy(() async {
        if (!email.contains('@')) {
          throw const AccountException('Enter your email address.');
        }
        await _backend!.gateway.sendCode(email);
        state = state.copyWith(
            phase: AccountPhase.codeSent, email: () => email.trim());
      });

  Future<void> verifyCode(String code) => _busy(() async {
        final user = await _backend!.gateway.verifyCode(state.email!, code);
        await _signedIn(user);
      });

  /// Back from "enter the code" to "enter your email".
  void cancelCode() => state =
      state.copyWith(phase: AccountPhase.signedOut, error: () => null);

  Future<void> syncNow() async => _scheduler?.syncNow();

  /// Called when the app returns to the foreground.
  void onResume() => _scheduler?.onResume();

  Future<void> signOut() => _busy(() => _endSession(null));

  Future<void> deleteAccount() => _busy(() async {
        _scheduler?.stop();
        await _backend!.gateway.deleteAccount();
        await _service!.detachAccount();
        await _device.remove(emailKey);
        await _endSession('Your account and its synced data were deleted. '
            'Everything on this device is kept.');
      });

  Future<void> _teardown() async {
    _scheduler?.stop();
    await _statusSub?.cancel();
    await _userSub?.cancel();
    await _service?.dispose();
    await _backend?.gateway.dispose();
    _scheduler = null;
    _service = null;
    _backend = null;
  }

  @override
  void dispose() {
    unawaited(_teardown());
    super.dispose();
  }
}
