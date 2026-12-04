import 'package:deen_audio/core/sync/sync_service.dart';
import 'package:deen_audio/features/account/data/account_labels.dart';
import 'package:deen_audio/features/account/data/account_state.dart';
import 'package:deen_audio/features/account/data/server_url_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 1, 12);

  test('timeAgo', () {
    expect(timeAgo(now.subtract(const Duration(seconds: 20)), now), 'just now');
    expect(timeAgo(now.subtract(const Duration(minutes: 5)), now), '5 min ago');
    expect(timeAgo(now.subtract(const Duration(hours: 3)), now), '3 h ago');
    expect(timeAgo(now.subtract(const Duration(days: 1)), now), 'yesterday');
    expect(timeAgo(now.subtract(const Duration(days: 4)), now), '4 days ago');
  });

  test('syncLine follows the status', () {
    final last = now.subtract(const Duration(minutes: 5));
    AccountState s(SyncStatus st, [DateTime? at]) =>
        AccountState(syncStatus: st, lastSyncedAt: at);
    expect(syncLine(s(SyncStatus.idle, last), now), 'Last synced 5 min ago');
    expect(syncLine(s(SyncStatus.idle), now), 'Not synced yet');
    expect(syncLine(s(SyncStatus.syncing, last), now), 'Syncing…');
    expect(syncLine(s(SyncStatus.offline, last), now),
        'Server unreachable · will retry · Last synced 5 min ago');
    expect(syncLine(s(SyncStatus.error), now), contains('Sync now'));
    final refused = syncLine(s(SyncStatus.refused, last), now);
    expect(refused, contains('refused'));
    expect(refused, isNot(contains('retry')));
  });

  test('server URL checks', () {
    expect(SyncServerConfig.validateUrl('https://sync.example.org'), isNull);
    expect(SyncServerConfig.validateUrl('sync.example.org'), isNotNull);
    expect(SyncServerConfig.validateUrl('ftp://x'), isNotNull);
    expect(SyncServerConfig.normalise(' https://a.org/// '), 'https://a.org');
    expect(serverHost('https://sync.example.org:8443'), 'sync.example.org');
  });

  test('http is refused unless the server is on this computer', () {
    String? check(String url, {bool lan = false}) =>
        SyncServerConfig.validateUrl(url, lanConfirmed: lan);

    expect(check('http://sync.example.org'), contains('https://'));
    expect(check('http://sync.example.org', lan: true), contains('https://'),
        reason: 'confirming does not unlock a public address');
    expect(check('http://8.8.8.8:8000', lan: true), isNotNull);
    expect(check('http://127.0.0.1.example.org', lan: true), isNotNull,
        reason: 'a public name that only looks like an address');
    expect(check('http://[2001:db8::1]:8000', lan: true), isNotNull);

    for (final url in [
      'http://localhost:8000',
      'http://127.0.0.1:54380',
      'http://127.8.9.10',
      'http://[::1]:8000',
      'HTTPS://Sync.Example.org',
    ]) {
      expect(check(url), isNull, reason: url);
    }
  });

  test('http on a private network needs the user to confirm it', () {
    for (final url in [
      'http://192.168.1.5:8000',
      'http://10.0.0.7',
      'http://172.16.0.1',
      'http://172.31.255.254:8000',
      'http://169.254.10.10',
      'http://100.100.1.2:8000',
      'http://[fd12:3456::1]:8000',
      'http://[fe80::1]:8000',
      'http://homelab.local:8000',
      'http://nas.lan',
    ]) {
      expect(classifyServerUrl(url), ServerTransport.ownNetwork, reason: url);
      expect(SyncServerConfig.validateUrl(url), contains('own network'),
          reason: url);
      expect(SyncServerConfig.validateUrl(url, lanConfirmed: true), isNull,
          reason: url);
    }
    expect(classifyServerUrl('http://172.32.0.1'), ServerTransport.open);
    expect(classifyServerUrl('http://192.169.1.1'), ServerTransport.open);
    expect(classifyServerUrl('http://999.1.1.1'), ServerTransport.open);
  });
}
