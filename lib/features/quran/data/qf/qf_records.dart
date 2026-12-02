import 'dart:convert';
import 'dart:typed_data';

import '../../../../core/network/quran_foundation/qf_models.dart';

/// A Content Sync record reduced to what the app stores. Built from snapshot
/// `records` and from ROW_CREATE / ROW_UPDATE `data` (the full row).
sealed class QfRow {
  const QfRow(this.recordId);

  /// The record's id (`record_key`).
  final int recordId;

  /// Parses one record of [group]; null when it is not stored (e.g. a
  /// quran_core verse, or a word that is an end-of-ayah marker).
  static QfRow? parse(QfGroup group, Map<String, dynamic> r) {
    final id = (r['id'] as num?)?.toInt();
    if (id == null) return null;
    switch (group) {
      case QfGroup.translations:
        final key = _verseKey(r['verse_key']);
        final text = r['text'];
        if (key == null || text is! String) return null;
        final notes = r['foot_notes'];
        return QfTranslation(
          id,
          key.$1,
          key.$2,
          text,
          notes is List && notes.isNotEmpty ? jsonEncode(notes) : null,
        );
      case QfGroup.tafsirs:
        final key = _verseKey(r['verse_key']);
        final text = r['text'];
        if (key == null || text is! String) return null;
        final from = _verseKey(r['group_verse_key_from']) ?? key;
        final to = _verseKey(r['group_verse_key_to']) ?? key;
        // A group never spans surahs; if it did, it runs to the surah's end.
        final end = from.$1 == to.$1 ? to.$2 : 999;
        return QfTafsir(id, from.$1, from.$2, end, text);
      case QfGroup.wordByWord:
        final word = (r['word_id'] as num?)?.toInt();
        final text = r['text'];
        if (word == null || text is! String) return null;
        return QfWordTranslation(id, word, text);
      case QfGroup.quranCore:
        if (r['record_type'] != 'word' || r['char_type_name'] != 'word') {
          return null;
        }
        final loc = '${r['location'] ?? ''}'.split(':');
        final position = (r['position'] as num?)?.toInt();
        if (loc.length < 2 || position == null) return null;
        final surah = int.tryParse(loc[0]), ayah = int.tryParse(loc[1]);
        if (surah == null || ayah == null) return null;
        return QfWord(id, surah, ayah, position);
    }
  }

  static (int, int)? _verseKey(Object? v) {
    if (v is! String) return null;
    final p = v.split(':');
    if (p.length != 2) return null;
    final s = int.tryParse(p[0]), a = int.tryParse(p[1]);
    return s == null || a == null ? null : (s, a);
  }

  /// Decodes a snapshot (`{records: […], sync_sequence, …}`) of [group].
  /// Pure: run it off the UI isolate for large snapshots.
  static QfSnapshotRows decodeSnapshot(QfGroup group, Uint8List bytes) {
    final root = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    final records = root['records'];
    if (records is! List) throw const FormatException('Snapshot: no records');
    return (
      rows: [
        for (final r in records)
          if (r is Map<String, dynamic>) ?parse(group, r),
      ],
      sequence: (root['sync_sequence'] as num?)?.toInt(),
    );
  }
}

/// The stored rows of a snapshot and the sequence it was taken at.
typedef QfSnapshotRows = ({List<QfRow> rows, int? sequence});

final class QfTranslation extends QfRow {
  const QfTranslation(
    super.recordId,
    this.surah,
    this.ayah,
    this.text,
    this.footnotes,
  );
  final int surah, ayah;
  final String text;
  final String? footnotes;
}

final class QfTafsir extends QfRow {
  const QfTafsir(super.recordId, this.surah, this.from, this.to, this.text);
  final int surah, from, to;
  final String text;
}

final class QfWordTranslation extends QfRow {
  const QfWordTranslation(super.recordId, this.wordId, this.text);
  final int wordId;
  final String text;
}

final class QfWord extends QfRow {
  const QfWord(super.recordId, this.surah, this.ayah, this.position);
  final int surah, ayah, position;
}
