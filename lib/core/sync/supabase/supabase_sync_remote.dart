import 'package:supabase_flutter/supabase_flutter.dart';

import '../sync_remote.dart';
import 'supabase_errors.dart';

/// [SyncRemote] over PostgREST on the self-hosted Supabase. Row-level
/// security limits every query to the signed-in user's rows, and the
/// `sync_before_write` trigger applies last-write-wins and server time, so
/// this class only moves rows.
class SupabaseSyncRemote implements SyncRemote {
  SupabaseSyncRemote(this._client);

  final SupabaseClient _client;

  @override
  Future<List<SyncRow>> upsert(String table, List<SyncRow> rows) async {
    try {
      final stored =
          await _client.from(table).upsert(rows, onConflict: 'id').select();
      return [for (final r in stored) Map<String, Object?>.from(r)];
    } catch (e, st) {
      throwSyncError(e, st, table);
    }
  }

  @override
  Future<List<SyncRow>> changedSince(
    String table, {
    DateTime? since,
    String? afterId,
    required int limit,
  }) async {
    try {
      var query = _client.from(table).select();
      if (since != null) {
        // Quoted: the timestamp contains '.' and ':', which PostgREST's
        // filter syntax otherwise reads as separators.
        final at = '"${since.toUtc().toIso8601String()}"';
        query = afterId == null
            ? query.gt('server_updated_at', since.toUtc().toIso8601String())
            : query.or('server_updated_at.gt.$at,'
                'and(server_updated_at.eq.$at,id.gt.$afterId)');
      }
      final rows = await query
          .order('server_updated_at', ascending: true)
          .order('id', ascending: true)
          .limit(limit);
      return [for (final r in rows) Map<String, Object?>.from(r)];
    } catch (e, st) {
      throwSyncError(e, st, table);
    }
  }
}
