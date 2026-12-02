import 'package:deen_audio/core/database/settings_repository.dart';
import 'package:deen_audio/features/quran/data/qf/qf_content_store.dart';

/// Settings read from a fixed map (writes are kept in memory).
class MapSettingsRepository implements SettingsRepository {
  MapSettingsRepository(Map<String, Object?> values) : values = {...values};

  final Map<String, Object?> values;

  @override
  Future<Object?> read(String key) async => values[key];

  @override
  Future<void> write(String key, Object? jsonValue) async =>
      values[key] = jsonValue;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Offline Quran.com content with placeholder texts for surah 1, ayah 1.
class FakeQfContentStore implements QfContentStore {
  @override
  Future<Map<int, String>> translation(int resourceId, int surah) async => {
    1: 'Downloaded<sup foot_note="9">1</sup> text',
  };

  @override
  Future<List<String>> tafsir(int resourceId, int surah, int ayah) async => [
    '<p>Placeholder tafsir body</p>',
  ];

  @override
  Future<Map<int, List<String>>> words(int resourceId, int surah) async => {
    1: ['(In) the name', 'of Allah', 'the Most Gracious'],
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
