import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/ayah_search_hit.dart';
import '../../../core/providers/foundation_providers.dart';
import '../data/quran_search_repository.dart';
import '../data/search_query.dart';
import 'quran_providers.dart';

/// Provides the [QuranSearchRepository] over the app database.
final quranSearchRepositoryProvider = Provider<QuranSearchRepository>(
  (ref) => QuranSearchRepository(ref.watch(appDatabaseProvider)),
);

/// The text in the search field. Kept while the app runs, so reopening the
/// search shows the last results.
final quranSearchTextProvider = StateProvider<String>((ref) => '');

/// The parsed search ([QuranSearchQuery]); only changes when the terms do.
final quranSearchQueryProvider = Provider<QuranSearchQuery>(
  (ref) => QuranSearchQuery.parse(ref.watch(quranSearchTextProvider)),
);

/// How long typing must pause before a search runs.
const quranSearchDebounce = Duration(milliseconds: 120);

/// Results for the current query, searched [quranSearchDebounce] after the
/// last keystroke. While a new search runs the previous results stay
/// available through `valueOrNull`, so the list never blanks out.
final quranSearchResultsProvider =
    FutureProvider.autoDispose<AyahSearchResults>((ref) async {
      final query = ref.watch(quranSearchQueryProvider);
      if (query.isEmpty) return AyahSearchResults.empty;
      var superseded = false;
      ref.onDispose(() => superseded = true);
      await Future<void>.delayed(quranSearchDebounce);
      // Typing went on meanwhile: this search is stale.
      if (superseded || ref.read(quranSearchQueryProvider) != query) {
        return AyahSearchResults.empty;
      }
      await ref.watch(quranInitProvider.future); // index exists once seeded
      return ref.watch(quranSearchRepositoryProvider).search(query);
    });

/// A request for the reader to scroll to (and, if [highlight], briefly
/// highlight) one ayah. [serial] tells two requests for the same ayah apart.
@immutable
class AyahFocusRequest {
  const AyahFocusRequest(
    this.surahNumber,
    this.ayahNumber,
    this.serial, {
    this.highlight = true,
  });

  final int surahNumber;
  final int ayahNumber;
  final int serial;

  /// False for a quiet reveal (restoring the last-read ayah): the ayah is
  /// put at the top without a highlight or an animation.
  final bool highlight;

  bool isFor(int surah, int ayah) => surah == surahNumber && ayah == ayahNumber;
}

/// The ayah the reader should bring into view and highlight, or null.
final ayahFocusRequestProvider = StateProvider<AyahFocusRequest?>(
  (ref) => null,
);

/// Opens search results in the reader (selects the surah, asks the reader to
/// scroll to and highlight the ayah).
class QuranSearchActions {
  QuranSearchActions(this._ref);

  final Ref _ref;
  var _serial = 0;

  void openAyah(int surahNumber, int ayahNumber) {
    _ref.read(selectedSurahNumberProvider.notifier).state = surahNumber;
    _ref.read(ayahFocusRequestProvider.notifier).state = AyahFocusRequest(
      surahNumber,
      ayahNumber,
      ++_serial,
    );
  }

  /// Opens [surahNumber] in the reader with [ayahNumber] at the top, quietly
  /// (last-read restore, Home's "Continue reading").
  void revealAyah(int surahNumber, int ayahNumber) {
    _ref.read(selectedSurahNumberProvider.notifier).state = surahNumber;
    _ref.read(ayahFocusRequestProvider.notifier).state = AyahFocusRequest(
      surahNumber,
      ayahNumber,
      ++_serial,
      highlight: false,
    );
  }
}

/// Provides [QuranSearchActions].
final quranSearchActionsProvider = Provider<QuranSearchActions>(
  (ref) => QuranSearchActions(ref),
);
