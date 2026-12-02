import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_flags.dart';
import '../data/adhkar_repository.dart';

/// Provides the asset loader for Hisn al-Muslim (English only behind
/// `DEEN_ADHKAR_ENGLISH`).
final adhkarRepositoryProvider = Provider<AdhkarRepository>(
  (ref) => AdhkarRepository(includeEnglish: ContentFlags.adhkarEnglish),
);

/// Provides the whole book, loaded once from the bundled asset.
final hisnBookProvider = FutureProvider<HisnBook>(
  (ref) => ref.watch(adhkarRepositoryProvider).load(),
);

/// Provides the open chapter's id (morning and evening by default).
final selectedChapterIdProvider = StateProvider<int>(
  (_) => HisnBook.featuredIds.first,
);

/// Provides the text filtering the chapter list.
final chapterFilterProvider = StateProvider<String>((_) => '');

/// Provides the open chapter, once the book is loaded.
final selectedChapterProvider = Provider<AsyncValue<AdhkarChapter?>>(
  (ref) => ref
      .watch(hisnBookProvider)
      .whenData((b) => b.chapter(ref.watch(selectedChapterIdProvider))),
);

/// Counts said so far this session, by dhikr id.
class DhikrCounts extends StateNotifier<Map<int, int>> {
  DhikrCounts() : super(const {});

  /// Counts one more for [d], up to its target.
  void tap(Dhikr d) {
    final now = state[d.id] ?? 0;
    if (now >= d.count) return;
    state = {...state, d.id: now + 1};
  }

  void reset(Iterable<Dhikr> items) =>
      state = {...state}..removeWhere((id, _) => items.any((d) => d.id == id));
}

/// Provides each dhikr's count this session (cleared on restart).
final dhikrCountsProvider = StateNotifierProvider<DhikrCounts, Map<int, int>>(
  (_) => DhikrCounts(),
);
