import 'package:flutter/foundation.dart';

/// The ayahs of one surah that are on screen in the reader, measured from
/// the laid-out ayahs (not estimated). Published by the reader through
/// `visibleAyahsProvider`; reading tracking and last-read use it.
@immutable
class VisibleAyahs {
  const VisibleAyahs(this.surah, this.first, this.last);

  final int surah;

  /// First and last ayah number on screen (inclusive).
  final int first;
  final int last;

  @override
  bool operator ==(Object other) =>
      other is VisibleAyahs &&
      other.surah == surah &&
      other.first == first &&
      other.last == last;

  @override
  int get hashCode => Object.hash(surah, first, last);

  @override
  String toString() => 'VisibleAyahs($surah:$first-$last)';
}

/// Where one laid-out ayah sits in the list, as scroll offsets.
typedef AyahExtent = ({int ayah, double top, double bottom});

/// The first and last ayah of [extents] that are on view in the window
/// [pixels] .. [pixels] + [viewport]. An ayah counts once at least
/// [minVisible] px of it (or all of it, if shorter) is inside the window, so
/// the last line of the ayah above does not count as "reading" it.
/// Null when none is.
({int first, int last})? visibleAyahRange(
  Iterable<AyahExtent> extents, {
  required double pixels,
  required double viewport,
  double minVisible = 24,
}) {
  int? first, last;
  final end = pixels + viewport;
  for (final e in extents) {
    final shown =
        (e.bottom < end ? e.bottom : end) - (e.top > pixels ? e.top : pixels);
    final height = e.bottom - e.top;
    if (shown < (height < minVisible ? height : minVisible) || shown <= 0) {
      continue;
    }
    if (first == null || e.ayah < first) first = e.ayah;
    if (last == null || e.ayah > last) last = e.ayah;
  }
  return first == null ? null : (first: first, last: last!);
}
