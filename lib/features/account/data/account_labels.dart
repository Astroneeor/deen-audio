import '../../../core/sync/sync_service.dart';
import 'account_state.dart';

/// "just now", "5 min ago", "3 h ago", "2 days ago".
String timeAgo(DateTime then, DateTime now) {
  final d = now.difference(then);
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) return '${d.inHours} h ago';
  return d.inDays == 1 ? 'yesterday' : '${d.inDays} days ago';
}

/// The Account tile's status line while signed in.
String syncLine(AccountState s, DateTime now) {
  final last = s.lastSyncedAt;
  final synced = last == null ? null : 'Last synced ${timeAgo(last, now)}';
  return switch (s.syncStatus) {
    SyncStatus.syncing => 'Syncing…',
    SyncStatus.offline =>
      'Server unreachable · will retry${synced == null ? '' : ' · $synced'}',
    SyncStatus.error => 'Sync failed · tap Sync now to retry',
    SyncStatus.refused =>
      'The server refused this account\'s changes · sync is paused',
    _ => synced ?? 'Not synced yet',
  };
}

/// The host part of the server address, for display.
String serverHost(String url) {
  final uri = Uri.tryParse(url);
  return uri == null || uri.host.isEmpty ? url : uri.host;
}
