/// Estimates which items of a list are on view from its scroll metrics,
/// treating items as equally tall (ayahs vary, so this is an approximation:
/// good enough for "which part of the surah is being read").
///
/// Returns 0-based inclusive indices. When the whole list fits, every item
/// is on view.
({int first, int last}) visibleIndexRange({
  required double pixels,
  required double maxScrollExtent,
  required double viewport,
  required int count,
}) {
  assert(count > 0);
  final extent = maxScrollExtent + viewport;
  if (maxScrollExtent <= 0 || extent <= 0) return (first: 0, last: count - 1);
  final top = (pixels / extent).clamp(0.0, 1.0);
  final bottom = ((pixels + viewport) / extent).clamp(0.0, 1.0);
  final first = (top * count).floor().clamp(0, count - 1);
  final last = ((bottom * count).ceil() - 1).clamp(first, count - 1);
  return (first: first, last: last);
}
