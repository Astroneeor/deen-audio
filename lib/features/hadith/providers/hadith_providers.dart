import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/content_pack.dart';
import '../../../core/models/hadith.dart';
import '../../../core/providers/foundation_providers.dart';
import '../../downloads/providers/content_providers.dart';
import '../data/hadith_bookmark_repository.dart';
import '../data/hadith_repository.dart';

/// Provides the [HadithRepository] over the downloaded collections.
final hadithRepositoryProvider = Provider<HadithRepository>(
  (ref) => HadithRepository(ref.watch(appDatabaseProvider)),
);

/// Provides the [HadithBookmarkRepository] (sync-ready hadith bookmarks).
final hadithBookmarkRepositoryProvider = Provider<HadithBookmarkRepository>(
  (ref) => HadithBookmarkRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(syncStamperProvider),
  ),
);

/// Provides the downloaded hadith collections (live).
final hadithCollectionsProvider = StreamProvider<List<HadithCollection>>(
  (ref) => ref.watch(hadithRepositoryProvider).watchCollections(),
);

/// Provides whether a downloaded collection has its categories (live).
final hadithHasCategoriesProvider = StreamProvider.family<bool, String>(
  (ref, id) => ref.watch(hadithRepositoryProvider).watchHasCategories(id),
);

/// Where the browse panel is: a collection and the categories opened in it
/// (innermost last). Empty path: the collection's top level.
typedef HadithPlace = ({String? collectionId, List<HadithCategory> path});

/// Moves around the browse panel and opens hadith.
class HadithBrowser extends StateNotifier<HadithPlace> {
  HadithBrowser(this._ref) : super((collectionId: null, path: const []));

  final Ref _ref;

  void openCollection(String id) {
    state = (collectionId: id, path: const []);
    _ref.read(selectedHadithKeyProvider.notifier).state = null;
  }

  void openCategory(HadithCategory category) {
    state = (
      collectionId: category.collectionId,
      path: [...state.path, category],
    );
    _ref.read(selectedHadithKeyProvider.notifier).state = null;
  }

  /// One level up: out of the innermost category, or out of the collection.
  void back() {
    state = state.path.isEmpty
        ? (collectionId: null, path: const [])
        : (
            collectionId: state.collectionId,
            path: state.path.sublist(0, state.path.length - 1),
          );
    _ref.read(selectedHadithKeyProvider.notifier).state = null;
  }

  /// Opens [key] in the reader.
  void openHadith(String key) =>
      _ref.read(selectedHadithKeyProvider.notifier).state = key;

  /// Back from the reader to the list.
  void closeHadith() =>
      _ref.read(selectedHadithKeyProvider.notifier).state = null;
}

/// Provides the browse position and its [HadithBrowser].
final hadithBrowserProvider = StateNotifierProvider<HadithBrowser, HadithPlace>(
  HadithBrowser.new,
);

/// Provides the hadith open in the reader (its key), or null for the list.
final selectedHadithKeyProvider = StateProvider<String?>((ref) => null);

/// Provides the categories shown in the browse panel for the current place.
final hadithCategoriesProvider = FutureProvider<List<HadithCategory>>((ref) {
  final place = ref.watch(hadithBrowserProvider);
  final id = place.collectionId;
  if (id == null) return const [];
  return ref
      .watch(hadithRepositoryProvider)
      .categories(id, parentId: place.path.lastOrNull?.id);
});

/// Provides the hadith listed in the reader pane for the current place: the
/// open category's, or the whole collection's when it has no categories.
final hadithListProvider = FutureProvider<List<HadithSummary>>((ref) async {
  final place = ref.watch(hadithBrowserProvider);
  final id = place.collectionId;
  if (id == null) return const [];
  final repo = ref.watch(hadithRepositoryProvider);
  final category = place.path.lastOrNull;
  if (category != null) return repo.inCategory(id, category.id);
  final top = await ref.watch(hadithCategoriesProvider.future);
  return top.isEmpty ? repo.inCollection(id) : const [];
});

/// Provides the hadith open in the reader, or null.
final selectedHadithProvider = FutureProvider<Hadith?>((ref) async {
  final key = ref.watch(selectedHadithKeyProvider);
  return key == null ? null : ref.watch(hadithRepositoryProvider).byKey(key);
});

/// Provides the bookmarked hadith keys, most recent first (live).
final hadithBookmarkKeysProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(hadithBookmarkRepositoryProvider).watchKeys(),
);

/// Provides the bookmarked hadith that are downloaded, most recent first.
final hadithBookmarksProvider = FutureProvider<List<HadithSummary>>((
  ref,
) async {
  final keys = await ref.watch(hadithBookmarkKeysProvider.future);
  return ref.watch(hadithRepositoryProvider).summaries(keys);
});

/// Provides whether one hadith is bookmarked.
final isHadithBookmarkedProvider = Provider.family<bool, String>(
  (ref, key) =>
      ref.watch(hadithBookmarkKeysProvider).valueOrNull?.contains(key) ?? false,
);

/// Provides the installed pack behind a collection (its version and credit),
/// or null while loading.
final collectionPackProvider = Provider.family<InstalledPack?, String>(
  (ref, collectionId) => ref.watch(installedPackProvider(collectionId)),
);

/// Provides whether the reader pane lists saved hadith instead of the
/// browse position.
final hadithShowSavedProvider = StateProvider<bool>((ref) => false);
