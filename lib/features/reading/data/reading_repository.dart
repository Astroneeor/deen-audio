import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/reading_session.dart';
import '../../../core/sync/sync_stamper.dart';
import 'reading_session_tracker.dart';

/// Reads and writes reading history (`reading_sessions`, sync-ready).
///
/// The tracker creates session ids (via the [SyncStamper]) and saves the same
/// session repeatedly as it grows; every save re-stamps `updated_at`,
/// `device_id` and `user_id`. Nothing here hard-deletes.
class ReadingRepository implements ReadingSessionSink {
  ReadingRepository(this._db, this._stamper);

  final AppDatabase _db;
  final SyncStamper _stamper;

  @override
  Future<void> saveSession(ReadingSession s) => _db
      .into(_db.readingSessions)
      .insertOnConflictUpdate(
        ReadingSessionsCompanion.insert(
          id: s.id,
          updatedAt: _stamper.nowUtc(),
          deviceId: _stamper.deviceId,
          userId: Value(_stamper.userId),
          startedAt: s.startedAt.toUtc(),
          endedAt: Value(s.endedAt.toUtc()),
          surahNumber: s.surahNumber,
          fromAyah: s.fromAyah,
          toAyah: s.toAyah,
        ),
      );

  /// Live (not soft-deleted) sessions, oldest first, now and on every change.
  /// A row without an end time (written elsewhere) counts as zero-length.
  Stream<List<ReadingSession>> watchSessions() =>
      (_db.select(_db.readingSessions)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.startedAt)]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                ReadingSession(
                  id: r.id,
                  surahNumber: r.surahNumber,
                  fromAyah: r.fromAyah,
                  toAyah: r.toAyah,
                  startedAt: r.startedAt,
                  endedAt: r.endedAt ?? r.startedAt,
                ),
            ],
          );
}
