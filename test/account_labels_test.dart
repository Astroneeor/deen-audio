import 'package:deen_audio/core/sync/sync_service.dart';
import 'package:deen_audio/features/account/data/account_labels.dart';
import 'package:deen_audio/features/account/data/account_state.dart';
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
    expect(SyncServerConfig.validateUrl('http://192.168.1.5:8000'), isNull);
    expect(SyncServerConfig.validateUrl('sync.example.org'), isNotNull);
    expect(SyncServerConfig.validateUrl('ftp://x'), isNotNull);
    expect(SyncServerConfig.normalise(' https://a.org/// '), 'https://a.org');
    expect(serverHost('https://sync.example.org:8443'), 'sync.example.org');
  });
}
