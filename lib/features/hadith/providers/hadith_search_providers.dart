import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/hadith.dart';
import '../../quran/data/search_query.dart';
import '../../quran/providers/quran_search_providers.dart';
import 'hadith_providers.dart';

/// How long typing must pause before a hadith search runs.
const hadithSearchDebounce = Duration(milliseconds: 150);

/// Hadith matching [query] after [hadithSearchDebounce], or empty when the
/// query changed meanwhile (read through [current]).
Future<List<HadithSummary>> _debouncedSearch(
  Ref ref,
  QuranSearchQuery query,
  QuranSearchQuery Function() current, {
  int limit = 50,
}) async {
  if (query.isEmpty) return const [];
  var superseded = false;
  ref.onDispose(() => superseded = true);
  await Future<void>.delayed(hadithSearchDebounce);
  if (superseded || current() != query) return const [];
  return ref.watch(hadithRepositoryProvider).search(query, limit: limit);
}

/// The text in the hadith screen's search field.
final hadithSearchTextProvider = StateProvider<String>((ref) => '');

/// The parsed hadith-screen search (Arabic folded like Quran search).
final hadithSearchQueryProvider = Provider<QuranSearchQuery>(
  (ref) => QuranSearchQuery.parse(ref.watch(hadithSearchTextProvider)),
);

/// Provides the hadith screen's search results (debounced; previous results
/// stay readable through `valueOrNull` while a new search runs).
final hadithSearchResultsProvider =
    FutureProvider.autoDispose<List<HadithSummary>>((ref) {
      final query = ref.watch(hadithSearchQueryProvider);
      return _debouncedSearch(
        ref,
        query,
        () => ref.read(hadithSearchQueryProvider),
      );
    });

/// Hadith shown in the global search panel's second section.
const globalHadithLimit = 8;

/// Provides hadith results for the global search panel (Ctrl+K): the same
/// text as the Quran results, shown in a second section.
final globalHadithResultsProvider =
    FutureProvider.autoDispose<List<HadithSummary>>((ref) {
      final query = ref.watch(quranSearchQueryProvider);
      return _debouncedSearch(
        ref,
        query,
        () => ref.read(quranSearchQueryProvider),
        limit: globalHadithLimit,
      );
    });
