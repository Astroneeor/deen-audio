import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:http/http.dart' as http;

import '../../../core/storage/file_store.dart';
import 'catalog.dart';
import 'qdc_timings.dart';

/// What [TimingsFetcher.fetch] found or did.
enum TimingsResult {
  /// Fetched and saved beside the audio.
  saved,

  /// Already beside the audio; nothing fetched.
  present,

  /// The catalog offers no timings for this file.
  notOffered,

  /// The audio on disk is missing or is not the recording the timings
  /// describe (e.g. downloaded from an older catalog). Nothing fetched.
  audioMismatch,

  /// The request or the response failed (offline, bad answer, disk error).
  failed,
}

/// Fetches a reciter file's ayah timings (its catalog `timingsUrl`) and
/// saves them as `<audio>.timings.json` in [AyahTimings.encode]'s format,
/// via a `.part` file that is renamed once written. Only called as part of a
/// download the user asked for, or for a recitation they are streaming.
class TimingsFetcher {
  TimingsFetcher({
    required http.Client client,
    required FileStore files,
    this.timeout = const Duration(seconds: 30),
  }) : _client = client,
       _files = files;

  final http.Client _client;
  final FileStore _files;
  final Duration timeout;

  /// Store path of the timings saved for the audio at [audioPath].
  static String pathFor(String audioPath) => '$audioPath.timings.json';

  /// Makes sure the timings for [file] (saved at [audioPath]) are on disk.
  /// Never throws. With [streamed] the audio is played from the catalog
  /// URL, which is the very recording the timings describe, so no file is
  /// expected at [audioPath]; the timings are still cached beside it.
  Future<TimingsResult> fetch(
    CatalogFile file,
    String audioPath, {
    bool streamed = false,
  }) async {
    final url = file.timingsUrl;
    final surah = file.surahNumber;
    if (url == null || surah == null) return TimingsResult.notOffered;
    final target = pathFor(audioPath);
    try {
      if (await _files.exists(target)) return TimingsResult.present;
      final size = streamed ? null : await _files.size(audioPath);
      final expected = file.sizeBytes;
      if (size != null &&
          (size == 0 || (expected != null && size != expected))) {
        return TimingsResult.audioMismatch;
      }
      final res = await _client.get(url).timeout(timeout);
      if (res.statusCode != 200) {
        throw http.ClientException('HTTP ${res.statusCode}', url);
      }
      final timings = parseQdcTimings(
        utf8.decode(res.bodyBytes),
        surah: surah,
        audioUrl: file.url,
      );
      final part = '$target.part';
      await _files.delete(part);
      final sink = await _files.openAppend(part);
      try {
        sink.add(utf8.encode(timings.encode()));
        await sink.flush();
      } finally {
        await sink.close();
      }
      await _files.rename(part, target);
      return TimingsResult.saved;
    } catch (e, st) {
      developer.log(
        'Ayah timings for ${file.id} failed',
        name: 'downloads',
        error: e,
        stackTrace: st,
      );
      await _files.delete('$target.part').catchError((Object _) {});
      return TimingsResult.failed;
    }
  }
}
