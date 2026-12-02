/// One stretch of Quran reading (`reading_sessions` table): a contiguous range
/// of ayahs within one surah and the UTC time it was read. Plain value class;
/// the reading repository maps rows to it.
class ReadingSession {
  const ReadingSession({
    required this.id,
    required this.surahNumber,
    required this.fromAyah,
    required this.toAyah,
    required this.startedAt,
    required this.endedAt,
  });

  /// UUID, generated on the device.
  final String id;
  final int surahNumber;

  /// First and last ayah covered (inclusive, 1-based).
  final int fromAyah;
  final int toAyah;

  /// UTC.
  final DateTime startedAt;

  /// UTC. Always set: the tracker stores a conservative provisional end, so a
  /// session cut short by a crash still holds only time actually read.
  final DateTime endedAt;

  Duration get duration {
    final d = endedAt.difference(startedAt);
    return d.isNegative ? Duration.zero : d;
  }

  ReadingSession copyWith({int? fromAyah, int? toAyah, DateTime? endedAt}) =>
      ReadingSession(
        id: id,
        surahNumber: surahNumber,
        fromAyah: fromAyah ?? this.fromAyah,
        toAyah: toAyah ?? this.toAyah,
        startedAt: startedAt,
        endedAt: endedAt ?? this.endedAt,
      );

  @override
  bool operator ==(Object other) =>
      other is ReadingSession &&
      other.id == id &&
      other.surahNumber == surahNumber &&
      other.fromAyah == fromAyah &&
      other.toAyah == toAyah &&
      other.startedAt == startedAt &&
      other.endedAt == endedAt;

  @override
  int get hashCode =>
      Object.hash(id, surahNumber, fromAyah, toAyah, startedAt, endedAt);

  @override
  String toString() =>
      'ReadingSession($surahNumber:$fromAyah-$toAyah, '
      '${startedAt.toIso8601String()} - ${endedAt.toIso8601String()})';
}
