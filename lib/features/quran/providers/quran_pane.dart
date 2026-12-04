import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import 'quran_providers.dart';
import 'quran_search_providers.dart';

/// What the Quran screen shows: beside the surah list in a desktop window,
/// as a page of its own on a phone. [list] is the phone's surah list (a
/// desktop window always has the list, and shows the reader for it).
enum QuranPane { reader, progress, bookmarks, list }

/// Moves the Quran screen between its panes. The screen renders from this
/// state only; the URL follows it ([quranLocationProvider]) and is applied
/// to it ([openRoute]).
class QuranPaneController extends StateNotifier<QuranPane> {
  QuranPaneController(this._ref) : super(QuranPane.list);

  final Ref _ref;

  void showReader() => state = QuranPane.reader;

  void showProgress() => state = QuranPane.progress;

  void showBookmarks() => state = QuranPane.bookmarks;

  void showList() => state = QuranPane.list;

  /// Opens [surah] in the reader (from "Continue reading").
  void openSurah(int surah) {
    _ref.read(selectedSurahNumberProvider.notifier).state = surah;
    state = QuranPane.reader;
  }

  /// Shows what the Quran tab's URL names: [page] is "progress",
  /// "bookmarks", a surah number (with [ayah] to scroll to and highlight),
  /// or null for the tab itself (as is anything else). The tab itself is
  /// the surah list on a phone ([compact]); a desktop window, where the
  /// list is always there, keeps what it shows. Returns whether [page]
  /// exists.
  bool openRoute(String? page, {int? ayah, required bool compact}) {
    if (page == 'progress' || page == 'bookmarks') {
      page == 'progress' ? showProgress() : showBookmarks();
      return true;
    }
    final surah = int.tryParse(page ?? '');
    if (surah == null || surah < 1 || surah > 114) {
      if (compact) showList();
      return page == null;
    }
    final selected = _ref.read(selectedSurahNumberProvider.notifier);
    if (ayah != null && ayah > 0) {
      _ref.read(quranSearchActionsProvider).openAyah(surah, ayah);
    } else if (selected.state != surah) {
      selected.state = surah;
      // A jump still waiting for another surah is no longer wanted.
      _ref.read(ayahFocusRequestProvider.notifier).state = null;
    }
    showReader();
    return true;
  }
}

/// Which pane the Quran screen shows (the surah list by default, beside
/// which a desktop window shows the reader).
final quranPaneProvider = StateNotifierProvider<QuranPaneController, QuranPane>(
  (ref) => QuranPaneController(ref),
);

/// The location the Quran tab's state asks for: the tab itself for the
/// surah list, `/quran/<surah>` for the reader, `/quran/progress`,
/// `/quran/bookmarks`.
final quranLocationProvider = Provider<String>(
  (ref) => switch (ref.watch(quranPaneProvider)) {
    QuranPane.list => AppRoutes.quran,
    QuranPane.reader => AppRoutes.surah(ref.watch(selectedSurahNumberProvider)),
    QuranPane.progress => AppRoutes.pageOf(AppRoutes.quran, 'progress'),
    QuranPane.bookmarks => AppRoutes.pageOf(AppRoutes.quran, 'bookmarks'),
  },
);
