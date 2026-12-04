import 'dart:async';
import 'dart:convert';

import '../../../core/storage/file_store.dart';

/// Remembers which categories a HadeethEnc category fetch has finished, so
/// an import that failed part-way (or was closed) continues from there
/// instead of repeating some 450 requests.
abstract class CategoryCheckpoint {
  /// Category id → the hadith ids fetched for it earlier.
  Future<Map<int, List<String>>> load();

  /// Records that [categoryId] is complete with [hadithIds].
  Future<void> save(int categoryId, List<String> hadithIds);

  /// Flushes and releases the checkpoint (keeps what was saved).
  Future<void> close();

  /// Forgets everything (after the import was written).
  Future<void> clear();
}

/// A [CategoryCheckpoint] in a file beside the pack's download, so deleting
/// the pack removes it. One JSON object per line: first `{"tag": …}`, then
/// `{"c": categoryId, "h": [hadith ids]}` appended as categories finish. A
/// file with another [tag] (a different pack version or language) and lines
/// cut short by a crash are ignored.
class FileCategoryCheckpoint implements CategoryCheckpoint {
  FileCategoryCheckpoint(this._files, this.path, {required this.tag});

  final FileStore _files;
  final String path;
  final String tag;

  IOSinkLike? _sink;
  Future<void> _tail = Future.value();
  var _startOnNewLine = false;
  var _hasHeader = false;

  @override
  Future<Map<int, List<String>>> load() async {
    final done = <int, List<String>>{};
    if (!await _files.exists(path)) return done;
    final text = utf8.decode(
      await _files
          .openRead(path)
          .fold<List<int>>(<int>[], (all, chunk) => all..addAll(chunk)),
      allowMalformed: true,
    );
    final lines = const LineSplitter().convert(text);
    if (lines.isEmpty || _decode(lines.first)?['tag'] != tag) {
      await _files.delete(path);
      return done;
    }
    _hasHeader = true;
    _startOnNewLine = !text.endsWith('\n');
    for (final line in lines.skip(1)) {
      final entry = _decode(line);
      final category = entry?['c'], ids = entry?['h'];
      if (category is int && ids is List) {
        done[category] = [for (final id in ids) '$id'];
      }
    }
    return done;
  }

  @override
  Future<void> save(int categoryId, List<String> hadithIds) =>
      _tail = _tail.then((_) async {
        try {
          final sink = _sink ??= await _files.openAppend(path);
          final lines = StringBuffer();
          if (!_hasHeader) {
            lines.writeln(jsonEncode({'tag': tag}));
          } else if (_startOnNewLine) {
            lines.writeln();
          }
          lines.writeln(jsonEncode({'c': categoryId, 'h': hadithIds}));
          sink.add(utf8.encode(lines.toString()));
          await sink.flush();
          _hasHeader = true;
          _startOnNewLine = false;
        } catch (_) {
          // A failed checkpoint write only costs a refetch next time.
        }
      });

  @override
  Future<void> close() async {
    await _tail;
    final sink = _sink;
    _sink = null;
    try {
      await sink?.close();
    } catch (_) {
      // Nothing to recover: the lines already flushed are what counts.
    }
  }

  @override
  Future<void> clear() async {
    await close();
    await _files.delete(path);
    _hasHeader = false;
    _startOnNewLine = false;
  }

  static Map<String, dynamic>? _decode(String line) {
    try {
      final value = jsonDecode(line);
      return value is Map<String, dynamic> ? value : null;
    } on FormatException {
      return null;
    }
  }
}
