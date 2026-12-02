import 'dart:convert';
import 'dart:developer' as developer;

import '../../../core/models/ayah_timings.dart';
import '../../../core/storage/file_store.dart';

/// Reads ayah timings saved beside downloaded recitations.
class TimingsRepository {
  const TimingsRepository(this._files);

  final FileStore _files;

  /// The timings at store path [path] for [surah]; null when the file is
  /// missing, damaged, or for another surah (a damaged file is logged, and
  /// the reader then plays without following along).
  Future<AyahTimings?> load(String path, {required int surah}) async {
    try {
      if (!await _files.exists(path)) return null;
      final text = await utf8.decodeStream(_files.openRead(path));
      final timings = AyahTimings.decode(text);
      return timings.surahNumber == surah ? timings : null;
    } catch (e, st) {
      developer.log(
        'Unreadable ayah timings at $path',
        name: 'recitation',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }
}
