import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/settings_repository.dart';
import '../../../core/models/content_pack.dart';
import '../../../core/providers/foundation_providers.dart';
import '../data/qf/qf_content_sync.dart';
import 'qf_providers.dart';

/// The reader's choice of one downloaded Quran.com resource (persisted as
/// its resource id under [settingsKey]; null means the default).
class QfChoiceNotifier extends StateNotifier<int?> {
  QfChoiceNotifier(this._repo, this.settingsKey) : super(null) {
    _load();
  }

  final SettingsRepository _repo;
  final String settingsKey;
  bool _changed = false;

  Future<void> _load() async {
    Object? raw;
    try {
      raw = await _repo.read(settingsKey);
    } catch (_) {
      return;
    }
    if (raw is int && mounted && !_changed) state = raw;
  }

  Future<void> set(int? resourceId) {
    _changed = true;
    state = resourceId;
    return _repo.write(settingsKey, resourceId).catchError((Object _) {});
  }
}

QfChoiceNotifier _choice(Ref ref, String key) =>
    QfChoiceNotifier(ref.watch(settingsRepositoryProvider), key);

/// The translation shown under each ayah: a downloaded Quran.com resource
/// id, or null for the bundled Saheeh International.
final translationChoiceProvider = StateNotifierProvider<QfChoiceNotifier, int?>(
  (ref) => _choice(ref, 'quran.translation'),
);

/// The word-by-word set shown on hover, or null for off.
final wordByWordChoiceProvider = StateNotifierProvider<QfChoiceNotifier, int?>(
  (ref) => _choice(ref, 'quran.wordByWord'),
);

/// The tafsir opened from an ayah, or null for the first downloaded one.
final tafsirChoiceProvider = StateNotifierProvider<QfChoiceNotifier, int?>(
  (ref) => _choice(ref, 'quran.tafsir'),
);

/// The installed pack of [kind] the user chose, if it is still installed.
InstalledPack? _active(
  Ref ref,
  String kind,
  int? chosen, {
  bool fallback = false,
}) {
  final installed = ref.watch(qfInstalledProvider(kind));
  for (final p in installed) {
    if (QfContentSync.parsePackId(p.id)?.$2 == chosen) return p;
  }
  return fallback ? installed.firstOrNull : null;
}

int? _idOf(InstalledPack? p) =>
    p == null ? null : QfContentSync.parsePackId(p.id)!.$2;

/// The downloaded translation in use, or null for the bundled one.
final activeTranslationProvider = Provider<InstalledPack?>(
  (ref) =>
      _active(ref, 'quranTranslation', ref.watch(translationChoiceProvider)),
);

/// The word-by-word set in use, or null when off.
final activeWordByWordProvider = Provider<InstalledPack?>(
  (ref) => _active(ref, 'wordByWord', ref.watch(wordByWordChoiceProvider)),
);

/// The tafsir in use (the chosen one, else the first downloaded).
final activeTafsirProvider = Provider<InstalledPack?>(
  (ref) =>
      _active(ref, 'tafsir', ref.watch(tafsirChoiceProvider), fallback: true),
);

/// The active downloaded translation of a surah (ayah → text), or null
/// when the bundled translation is in use.
final surahTranslationProvider = FutureProvider.autoDispose
    .family<Map<int, String>?, int>((ref, surah) async {
      final id = _idOf(ref.watch(activeTranslationProvider));
      if (id == null) return null;
      return ref.watch(qfContentStoreProvider).translation(id, surah);
    });

/// The active word-by-word glosses of a surah (ayah → words), or null.
final surahWordsProvider = FutureProvider.autoDispose
    .family<Map<int, List<String>>?, int>((ref, surah) async {
      final id = _idOf(ref.watch(activeWordByWordProvider));
      if (id == null) return null;
      return ref.watch(qfContentStoreProvider).words(id, surah);
    });

/// The active tafsir's text for one ayah (`(surah, ayah)`).
final ayahTafsirProvider = FutureProvider.autoDispose
    .family<List<String>, (int, int)>((ref, key) async {
      final id = _idOf(ref.watch(activeTafsirProvider));
      if (id == null) return const [];
      return ref.watch(qfContentStoreProvider).tafsir(id, key.$1, key.$2);
    });
