import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'app_log.dart';

/// Name of the log folder inside the app-support folder, and of the current
/// log file in it. The release workflow's smoke tests read this file.
const logFolderName = 'logs';
const logFileName = 'deen_audio.log';

/// Appends lines to `deen_audio.log`. When the file would grow past
/// [maxBytes] it becomes `deen_audio.log.1` (replacing the previous one) and
/// a new file starts, so the two together stay under about 1 MB.
///
/// Writes are synchronous: lines are few, and a line must be on disk before
/// a crash that follows it.
class FileLogSink implements LogSink {
  FileLogSink(this.directory, {this.maxBytes = 512 * 1024});

  final Directory directory;
  final int maxBytes;
  int? _size;

  File get file => File(p.join(directory.path, logFileName));
  File get previousFile => File('${file.path}.1');

  @override
  void write(String line) {
    try {
      final bytes = utf8.encode('$line\n');
      var size = _size ??= file.existsSync() ? file.lengthSync() : 0;
      if (size > 0 && size + bytes.length > maxBytes) {
        if (previousFile.existsSync()) previousFile.deleteSync();
        file.renameSync(previousFile.path);
        size = 0;
      }
      file.writeAsBytesSync(bytes, mode: FileMode.append);
      _size = size + bytes.length;
    } on FileSystemException {
      // Disk full, folder removed...: drop the line and look again next time.
      _size = null;
    }
  }
}

/// Starts the file log in `<app support>/logs`. When [appSupport] is not
/// known (null) or that folder cannot be created, the log goes to
/// `<fallback>/logs` instead ([fallback] defaults to `deen_audio` in the
/// system temp folder), so a start that fails that early still leaves
/// something to read. Never throws: with no usable folder at all the app
/// runs with [AppLog.none].
AppLog startFileLog(Directory? appSupport, {Directory? fallback}) {
  for (final base in [() => appSupport, () => fallback ?? _tempLogBase()]) {
    try {
      final parent = base();
      if (parent == null) continue;
      final dir = Directory(p.join(parent.path, logFolderName))
        ..createSync(recursive: true);
      final env = Platform.environment;
      return AppLog(
        FileLogSink(dir),
        folder: dir.path,
        homeFolders: [?env['USERPROFILE'], ?env['HOME']],
      );
    } catch (_) {
      // Try the next place.
    }
  }
  return AppLog.none;
}

Directory _tempLogBase() =>
    Directory(p.join(Directory.systemTemp.path, 'deen_audio'));

/// Opens [folder] in the system file manager; false if that failed.
Future<bool> openFolderInFileManager(String folder) async {
  final command = Platform.isWindows
      ? 'explorer.exe'
      : Platform.isMacOS
      ? 'open'
      : 'xdg-open';
  try {
    await Process.start(command, [folder], mode: ProcessStartMode.detached);
    return true;
  } catch (_) {
    return false;
  }
}
