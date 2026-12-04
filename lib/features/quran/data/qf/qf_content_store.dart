import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/quran_foundation/qf_models.dart';
import 'qf_records.dart';

/// Stores and reads Quran Foundation content kept offline through Content
/// Sync: translations, tafsir, word-by-word translations and word positions.
class QfContentStore {
  QfContentStore(this._db);

  final AppDatabase _db;

  /// Replaces every stored row of one resource with [rows] (a snapshot).
  /// [record], when given, runs in the same transaction after the rows are
  /// written (a first install records the pack there), so the rows and
  /// their record are committed together or not at all.
  Future<void> replaceResource(
    QfGroup group,
    int id,
    List<QfRow> rows, {
    Future<void> Function()? record,
  }) => _db.transaction(() async {
    await removeResource(group, id);
    await _db.batch((b) {
      for (final row in rows) {
        _insert(b, id, row);
      }
    });
    await record?.call();
  });

  /// Inserts or replaces one row (ROW_CREATE / ROW_UPDATE).
  Future<void> upsertRow(int id, QfRow row) =>
      _db.batch((b) => _insert(b, id, row));

  /// Deletes one row by its record id (ROW_DELETE).
  Future<void> deleteRow(QfGroup group, int id, int recordId) async {
    switch (group) {
      case QfGroup.translations:
        await (_db.delete(_db.quranTranslations)..where(
              (t) => t.resourceId.equals(id) & t.recordId.equals(recordId),
            ))
            .go();
      case QfGroup.tafsirs:
        await (_db.delete(_db.tafsirEntries)..where(
              (t) => t.resourceId.equals(id) & t.recordId.equals(recordId),
            ))
            .go();
      case QfGroup.wordByWord:
        await (_db.delete(_db.wordTranslations)..where(
              (t) => t.resourceId.equals(id) & t.recordId.equals(recordId),
            ))
            .go();
      case QfGroup.quranCore:
        await (_db.delete(
          _db.quranWords,
        )..where((t) => t.wordId.equals(recordId))).go();
    }
  }

  /// Deletes everything stored for one resource.
  Future<void> removeResource(QfGroup group, int id) async {
    switch (group) {
      case QfGroup.translations:
        await (_db.delete(
          _db.quranTranslations,
        )..where((t) => t.resourceId.equals(id))).go();
      case QfGroup.tafsirs:
        await (_db.delete(
          _db.tafsirEntries,
        )..where((t) => t.resourceId.equals(id))).go();
      case QfGroup.wordByWord:
        await (_db.delete(
          _db.wordTranslations,
        )..where((t) => t.resourceId.equals(id))).go();
      case QfGroup.quranCore:
        await _db.delete(_db.quranWords).go();
    }
  }

  void _insert(Batch b, int id, QfRow row) {
    switch (row) {
      case QfTranslation r:
        b.insert(
          _db.quranTranslations,
          QuranTranslationsCompanion.insert(
            resourceId: id,
            recordId: r.recordId,
            surah: r.surah,
            ayah: r.ayah,
            body: r.text,
            footnotesJson: Value(r.footnotes),
          ),
          mode: InsertMode.insertOrReplace,
        );
      case QfTafsir r:
        b.insert(
          _db.tafsirEntries,
          TafsirEntriesCompanion.insert(
            resourceId: id,
            recordId: r.recordId,
            surah: r.surah,
            ayahFrom: r.from,
            ayahTo: r.to,
            body: r.text,
          ),
          mode: InsertMode.insertOrReplace,
        );
      case QfWordTranslation r:
        b.insert(
          _db.wordTranslations,
          WordTranslationsCompanion.insert(
            resourceId: id,
            recordId: r.recordId,
            wordId: r.wordId,
            body: r.text,
          ),
          mode: InsertMode.insertOrReplace,
        );
      case QfWord r:
        b.insert(
          _db.quranWords,
          QuranWordsCompanion.insert(
            wordId: Value(r.recordId), // integer PK: rowid alias
            surah: r.surah,
            ayah: r.ayah,
            position: r.position,
          ),
          mode: InsertMode.insertOrReplace,
        );
    }
  }

  /// Translation [resourceId]'s text for each ayah of [surah].
  Future<Map<int, String>> translation(int resourceId, int surah) async {
    final rows =
        await (_db.select(_db.quranTranslations)..where(
              (t) => t.resourceId.equals(resourceId) & t.surah.equals(surah),
            ))
            .get();
    return {for (final r in rows) r.ayah: r.body};
  }

  /// Tafsir [resourceId]'s entries covering [surah]:[ayah] (non-empty only).
  Future<List<String>> tafsir(int resourceId, int surah, int ayah) =>
      (_db.select(_db.tafsirEntries)
            ..where(
              (t) =>
                  t.resourceId.equals(resourceId) &
                  t.surah.equals(surah) &
                  t.ayahFrom.isSmallerOrEqualValue(ayah) &
                  t.ayahTo.isBiggerOrEqualValue(ayah) &
                  t.body.equals('').not(),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.ayahFrom)]))
          .map((r) => r.body)
          .get();

  /// Word-by-word translation [resourceId] for each ayah of [surah]:
  /// ayah → word texts in reading order.
  Future<Map<int, List<String>>> words(int resourceId, int surah) async {
    final rows = await _db
        .customSelect(
          'SELECT w.ayah, w.position, t.body FROM quran_words w '
          'INNER JOIN word_translations t '
          'ON t.word_id = w.word_id AND t.resource_id = ? '
          'WHERE w.surah = ? ORDER BY w.ayah, w.position',
          variables: [Variable(resourceId), Variable(surah)],
          readsFrom: {_db.quranWords, _db.wordTranslations},
        )
        .get();
    final out = <int, List<String>>{};
    for (final r in rows) {
      out
          .putIfAbsent(r.read<int>('ayah'), () => [])
          .add(r.read<String>('body'));
    }
    return out;
  }

  /// Whether word positions (quran_core) are stored.
  Future<bool> hasWordPositions() async =>
      (await (_db.select(_db.quranWords)..limit(1)).get()).isNotEmpty;
}
