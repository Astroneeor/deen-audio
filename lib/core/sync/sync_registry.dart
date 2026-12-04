import '../database/app_database.dart';
import 'sync_table.dart';

/// User settings that stay on this device even when signed in. The prayer
/// location is precise personal data and usually differs per device, so it
/// is never uploaded (data minimisation; see the accounts-and-sync design).
const localOnlySettingKeys = {'prayer.location'};

/// Columns that hold the id of a row in another synced table: parent table
/// name → (child table name, column). When a parent row gets a new id (see
/// `SyncSteps.push`), these follow it.
const syncReferences = {
  'playlists': [('playlist_items', 'playlist_id')],
};

/// Every synced table, in push/pull order (parents before children).
///
/// Adding a sync-ready table (one that uses `SyncColumns` and has a matching
/// server table in supabase/migrations) is one line here.
List<SyncTable> syncTables(AppDatabase db) => [
  db.settings.synced(
    localOnly: (row) => localOnlySettingKeys.contains(row['key']),
  ),
  db.bookmarks.synced(),
  db.playlists.synced(),
  db.playlistItems.synced(),
  db.trackStates.synced(),
  db.readingSessions.synced(),
  db.hadithBookmarks.synced(),
];
