import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/ayah.dart';
import '../../../core/models/bookmark.dart';
import '../../../core/models/surah.dart';
import 'quran_providers.dart';

/// A bookmark with its ayah text and surah, for the Bookmarks view.
typedef BookmarkEntry = ({Bookmark bookmark, Ayah? ayah, Surah? surah});

/// Every bookmark in Quran order, with the bookmarked ayah's text. Loads
/// each bookmarked surah once; keeps the previous list while reloading.
final bookmarkEntriesProvider = FutureProvider<List<BookmarkEntry>>((
  ref,
) async {
  final bookmarks = await ref.watch(bookmarksStreamProvider.future);
  await ref.watch(quranInitProvider.future);
  final surahs = {
    for (final s in await ref.watch(surahsProvider.future)) s.number: s,
  };
  final repo = ref.watch(quranRepositoryProvider);
  final ayahsOf = <int, Map<int, Ayah>>{};
  for (final n in {for (final b in bookmarks) b.surahNumber}) {
    ayahsOf[n] = {for (final a in await repo.getAyahs(n)) a.ayahNumber: a};
  }
  final sorted = [...bookmarks]
    ..sort(
      (a, b) => a.surahNumber != b.surahNumber
          ? a.surahNumber.compareTo(b.surahNumber)
          : a.ayahNumber.compareTo(b.ayahNumber),
    );
  return [
    for (final b in sorted)
      (
        bookmark: b,
        ayah: ayahsOf[b.surahNumber]?[b.ayahNumber],
        surah: surahs[b.surahNumber],
      ),
  ];
});
