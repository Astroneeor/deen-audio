import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/settings_repository.dart';
import '../../../core/models/track.dart';
import '../../../core/providers/foundation_providers.dart';
import '../../downloads/data/catalog.dart';
import '../../downloads/providers/download_providers.dart';
import '../../library/providers/library_providers.dart';
import '../../quran/providers/quran_providers.dart';
import '../data/recitation_finder.dart';

/// Persisted default reciter (settings key `recitation.defaultReciter`), the
/// name of a catalog reciter pack or of a Library Quran track's artist.
/// Like the other settings, a change made before the saved value has loaded
/// wins over it, and persistence is best-effort.
class DefaultReciterNotifier extends StateNotifier<String?> {
  DefaultReciterNotifier(this._repo) : super(null) {
    loaded = _load();
  }

  static const settingsKey = 'recitation.defaultReciter';

  final SettingsRepository _repo;
  bool _changed = false;

  /// Completes when the saved value has been read (or found missing).
  late final Future<void> loaded;

  Future<void> _load() async {
    Object? raw;
    try {
      raw = await _repo.read(settingsKey);
    } catch (_) {
      return;
    }
    if (raw is String && raw.isNotEmpty && mounted && !_changed) state = raw;
  }

  /// Saves [name] as the default; null clears it.
  Future<void> set(String? name) {
    _changed = true;
    state = name;
    return _repo.write(settingsKey, name).catchError((Object _) {});
  }
}

/// The default reciter chosen in Settings (null: none chosen yet).
final defaultReciterProvider =
    StateNotifierProvider<DefaultReciterNotifier, String?>(
      (ref) => DefaultReciterNotifier(ref.watch(settingsRepositoryProvider)),
    );

/// The reciter picked in the reader for this session (null: use the
/// default). Not persisted; Settings holds the lasting choice.
final readerReciterProvider = StateProvider<String?>((ref) => null);

/// The Library's tracks for recitation lookups (empty until loaded).
final recitationTracksProvider = Provider<List<Track>>(
  (ref) => ref.watch(tracksStreamProvider).valueOrNull ?? const [],
);

/// The download catalog, or null while loading or if it failed to load.
final recitationCatalogProvider = Provider<Catalog?>(
  (ref) => ref.watch(catalogProvider).valueOrNull,
);

/// Every reciter the reader and Settings can offer (catalog packs and
/// Library Quran artists), sorted by name.
final reciterChoicesProvider = Provider<List<String>>(
  (ref) => reciterNames(
    ref.watch(recitationTracksProvider),
    ref.watch(recitationCatalogProvider),
  ),
);

/// The reciter used when none was picked for the task at hand: the default
/// from Settings, else the first with any recitation on this device, else
/// the catalog's default reciter (streamed), else the first offered. Null
/// when there is no reciter at all.
final preferredReciterProvider = Provider<String?>((ref) {
  final choices = ref.watch(reciterChoicesProvider);
  if (choices.isEmpty) return null;
  final saved = ref.watch(defaultReciterProvider);
  if (saved != null && choices.contains(saved)) return saved;
  final have = ref.watch(reciterAvailabilityProvider);
  final fromCatalog = catalogDefaultReciter(
    ref.watch(recitationCatalogProvider),
  );
  return choices.where((r) => have[r]?.isNotEmpty ?? false).firstOrNull ??
      (choices.contains(fromCatalog) ? fromCatalog : null) ??
      choices.first;
});

/// The reciter the reader uses for the open surah: the session pick, else
/// the default, else the first reciter who has this surah on this device,
/// else [preferredReciterProvider].
final activeReciterProvider = Provider<String?>((ref) {
  final choices = ref.watch(reciterChoicesProvider);
  if (choices.isEmpty) return null;
  final pick =
      ref.watch(readerReciterProvider) ?? ref.watch(defaultReciterProvider);
  if (pick != null && choices.contains(pick)) return pick;
  final surah = ref.watch(selectedSurahNumberProvider);
  final have = ref.watch(reciterAvailabilityProvider);
  return choices.where((r) => have[r]!.contains(surah)).firstOrNull ??
      ref.watch(preferredReciterProvider);
});

/// Surah numbers each offered reciter has on this device, for marking
/// which reciters have the open surah downloaded.
final reciterAvailabilityProvider = Provider<Map<String, Set<int>>>((ref) {
  final tracks = ref.watch(recitationTracksProvider);
  return {
    for (final r in ref.watch(reciterChoicesProvider))
      r: availableSurahs(tracks, r),
  };
});

/// Surah numbers each offered reciter can stream from the catalog, for
/// telling "streams" from "not available" in the reciter picker.
final reciterStreamableProvider = Provider<Map<String, Set<int>>>((ref) {
  final catalog = ref.watch(recitationCatalogProvider);
  return {
    for (final r in ref.watch(reciterChoicesProvider))
      r: streamableSurahs(catalog, r),
  };
});
