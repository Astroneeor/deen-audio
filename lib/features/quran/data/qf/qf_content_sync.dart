import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import '../../../../core/models/content_pack.dart';
import '../../../../core/network/quran_foundation/qf_client.dart';
import '../../../downloads/data/content_pack_store.dart';
import 'qf_content_store.dart';
import 'qf_records.dart';

/// Runs [task] off the UI isolate ([Isolate.run] in the app).
typedef QfRunner = Future<R> Function<R>(FutureOr<R> Function() task);

/// Keeps Quran Foundation resources offline the way the developer terms
/// allow: only through Content Sync. A download bootstraps the resource
/// (`bootstrap=true`, then its snapshot replaces local rows) and stores the
/// sync token; [syncDue] applies later changes in sequence order at least
/// every 7 days, including deletions. Removing a resource deletes its rows.
class QfContentSync {
  QfContentSync({
    required QfClient client,
    required QfContentStore content,
    required ContentPackStore packs,
    QfRunner? runner,
    DateTime Function()? now,
  }) : _client = client,
       _content = content,
       _packs = packs,
       _runner = runner ?? _isolateRun,
       _now = now ?? DateTime.now;

  static Future<R> _isolateRun<R>(FutureOr<R> Function() task) =>
      Isolate.run(task);

  /// The credit Quran Foundation asks for wherever its data is shown.
  static const credit = 'Quran data provided by Quran Foundation';
  static const creditUrl = 'https://quran.foundation/';

  /// The terms require a sync at least this often (when online).
  static const syncInterval = Duration(days: 7);

  /// The word positions word-by-word needs (`quran_core`).
  static const wordPositions = QfResource(
    group: QfGroup.quranCore,
    id: 1,
    name: 'Quran word positions',
  );

  final QfClient _client;
  final QfContentStore _content;
  final ContentPackStore _packs;
  final QfRunner _runner;
  final DateTime Function() _now;

  /// `qf-<group>-<id>` → (group, id), or null for other packs.
  static (QfGroup, int)? parsePackId(String packId) {
    final m = RegExp(r'^qf-(.+)-(\d+)$').firstMatch(packId);
    final group = m == null ? null : QfGroup.byName(m.group(1)!);
    return group == null ? null : (group, int.parse(m!.group(2)!));
  }

  /// The `content_packs.kind` of a group.
  static String kindOf(QfGroup g) => switch (g) {
    QfGroup.translations => 'quranTranslation',
    QfGroup.tafsirs => 'tafsir',
    QfGroup.wordByWord => 'wordByWord',
    QfGroup.quranCore => 'quranCore',
  };

  /// Downloads [r] for offline use (and the word positions first, for
  /// word-by-word).
  Future<void> install(QfResource r) async {
    if (r.group == QfGroup.wordByWord && !await _content.hasWordPositions()) {
      await _bootstrap(wordPositions);
    }
    await _bootstrap(r);
  }

  /// The snapshot's rows and the pack record are committed together, so a
  /// quit at any point leaves either nothing or a resource the user can see
  /// and delete (its sync token comes last; without one the next sync
  /// bootstraps again). A first install that fails part-way removes both.
  Future<void> _bootstrap(QfResource r) async {
    final installed = await _packs.get(r.packId) != null;
    try {
      var created = false;
      final token = await _run(
        r.filter,
        null,
        (m) => created |= m.type == 'RESOURCE_CREATE',
        record: () => _packs.markInstalled(
          id: r.packId,
          kind: kindOf(r.group),
          title: r.name,
          version: 'Quran.com',
          attribution: [?r.authorName, credit].join(' · '),
          sourceUrl: 'https://quran.com',
          language: r.languageName,
        ),
      );
      if (!created) throw StateError('${r.name} is not available to download');
      await _packs.markChecked(r.packId, syncToken: token);
    } catch (_) {
      if (!installed) {
        await _content.removeResource(r.group, r.id);
        await _packs.remove(r.packId);
      }
      rethrow;
    }
  }

  /// Follows every page from the first and applies its changes in order;
  /// returns the final page's sync token. [record] is committed with each
  /// snapshot's rows.
  Future<String?> _run(
    String filter,
    String? token,
    void Function(QfMutation) seen, {
    Future<void> Function()? record,
  }) async {
    var page = await _client.sync(resources: filter, syncToken: token);
    while (true) {
      for (final m in page.mutations) {
        seen(m);
        await _apply(m, record);
      }
      if (!page.hasMore || page.nextPageUrl == null) return page.nextSyncToken;
      page = await _client.nextPage(page.nextPageUrl!);
    }
  }

  Future<void> _apply(QfMutation m, [Future<void> Function()? record]) async {
    final group = QfGroup.byName(m.group);
    if (group == null) return;
    switch (m.type) {
      case 'RESOURCE_CREATE' || 'RESOURCE_INVALIDATE':
        final url = m.snapshotUrl;
        if (url == null) return;
        final bytes = await _client.snapshot(url);
        final snap = await _decode(_runner, group, bytes);
        await _content.replaceResource(
          group,
          m.resourceId,
          snap.rows,
          record: record,
        );
      case 'RESOURCE_DELETE':
        await _content.removeResource(group, m.resourceId);
        await _packs.remove(
          QfResource(group: group, id: m.resourceId, name: '').packId,
        );
      case 'ROW_CREATE' || 'ROW_UPDATE':
        final row = m.data == null ? null : QfRow.parse(group, m.data!);
        if (row != null) await _content.upsertRow(m.resourceId, row);
      case 'ROW_DELETE':
        final id = int.tryParse(m.recordKey ?? '');
        if (id != null) await _content.deleteRow(group, m.resourceId, id);
    }
  }

  /// Static, so the isolate closure captures only the group and bytes.
  static Future<QfSnapshotRows> _decode(
    QfRunner run,
    QfGroup group,
    Uint8List bytes,
  ) => run(() => QfRow.decodeSnapshot(group, bytes));

  /// Installed Quran Foundation packs whose last sync is older than
  /// [syncInterval] (or all, with [force]).
  Future<List<InstalledPack>> duePacks({bool force = false}) async {
    final now = _now().toUtc();
    return [
      for (final p in await _packs.all())
        if (parsePackId(p.id) != null &&
            (force ||
                p.checkedAt == null ||
                now.difference(p.checkedAt!) >= syncInterval))
          p,
    ];
  }

  /// Syncs every due pack; returns how many were synced. A pack that fails
  /// is skipped (tried again next time); the first error is rethrown after
  /// the others ran.
  Future<int> syncDue({bool force = false}) async {
    Object? firstError;
    var synced = 0;
    for (final p in await duePacks(force: force)) {
      final (group, id) = parsePackId(p.id)!;
      final filter = '${group.name}:$id';
      try {
        String? token;
        try {
          token = await _run(filter, p.syncToken, (_) {});
        } on QfApiException catch (e) {
          if (!e.resyncRequired) rethrow;
          token = await _run(filter, null, (_) {}); // re-bootstrap
        }
        // A RESOURCE_DELETE may have removed the pack meanwhile.
        if (await _packs.get(p.id) != null) {
          await _packs.markChecked(p.id, syncToken: token);
        }
        synced++;
      } catch (e) {
        firstError ??= e;
      }
    }
    if (firstError != null) throw firstError;
    return synced;
  }

  /// Deletes a downloaded resource (and the word positions once no
  /// word-by-word set needs them).
  Future<void> remove(String packId) async {
    final parsed = parsePackId(packId);
    if (parsed == null) return;
    await _content.removeResource(parsed.$1, parsed.$2);
    await _packs.remove(packId);
    if (parsed.$1 == QfGroup.wordByWord) {
      final left = (await _packs.all()).where((p) => p.kind == 'wordByWord');
      if (left.isEmpty) {
        await _content.removeResource(QfGroup.quranCore, 1);
        await _packs.remove(wordPositions.packId);
      }
    }
  }
}
