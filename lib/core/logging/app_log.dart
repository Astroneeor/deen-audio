import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where log lines go. The desktop build writes a small rotating file
/// (file_log_sink.dart); tests collect lines in memory.
abstract class LogSink {
  void write(String line);
}

/// The app's diagnostic log: startup steps, messages the code already sends
/// to [debugPrint], and uncaught errors. A release build has no console, so
/// this is the only thing the owner can send when something fails.
///
/// Nothing personal is written: home-folder paths, e-mail addresses and
/// sign-in tokens are replaced before a line reaches the sink (see [redact]).
class AppLog {
  AppLog(
    this._sink, {
    this.folder,
    Iterable<String> homeFolders = const [],
    DateTime Function()? now,
  }) : _homes = _usable(homeFolders),
       _now = now ?? DateTime.now;

  /// A log that drops everything (tests, web, or the log folder could not
  /// be created).
  static final none = AppLog(null);

  final LogSink? _sink;

  /// Folder holding the log files, shown in Settings → About. Null when
  /// nothing is written to disk.
  final String? folder;

  final List<String> _homes;
  final DateTime Function() _now;

  DebugPrintCallback? _previousPrint;
  FlutterExceptionHandler? _previousFlutterError;
  ErrorCallback? _previousPlatformError;
  bool _installed = false;

  /// Longest line kept; anything longer is cut (a stack trace, say).
  static const maxLineLength = 6000;

  static List<String> _usable(Iterable<String> folders) {
    final list = [
      for (final f in folders)
        if (f.trim().length > 3) f.trim(),
    ];
    // Longest first, so a nested folder is not left half replaced.
    list.sort((a, b) => b.length.compareTo(a.length));
    return list;
  }

  void info(String message) => _write('I', message);

  void warn(String message) => _write('W', message);

  /// [what] says what was being done; the error and stack follow.
  void error(String what, Object error, [StackTrace? stack]) =>
      _write('E', '$what: $error${stack == null ? '' : '\n$stack'}');

  void _write(String level, String message) {
    final sink = _sink;
    if (sink == null) return;
    try {
      var text = redact(message, homeFolders: _homes);
      if (text.length > maxLineLength) {
        text = '${text.substring(0, maxLineLength)} […]';
      }
      sink.write('${_now().toUtc().toIso8601String()} $level $text');
    } catch (_) {
      // Logging must never break the app.
    }
  }

  /// Routes [debugPrint], framework errors and uncaught async errors into
  /// the log (and still on to whatever handled them before). Call once,
  /// right after the binding is initialised.
  void install() {
    if (_installed || _sink == null) return;
    _installed = true;

    final print = _previousPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) info(message);
      print(message, wrapWidth: wrapWidth);
    };

    final onFlutterError = _previousFlutterError = FlutterError.onError;
    FlutterError.onError = (details) {
      error(
        'Flutter error${details.context == null ? '' : ' ${details.context}'}',
        details.exception,
        details.stack,
      );
      onFlutterError?.call(details);
    };

    final onPlatformError = _previousPlatformError =
        PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (e, stack) {
      error('Uncaught error', e, stack);
      // false: the engine still reports it on the console, as before.
      return onPlatformError?.call(e, stack) ?? false;
    };
  }

  /// Puts the previous handlers back (tests).
  void uninstall() {
    if (!_installed) return;
    _installed = false;
    debugPrint = _previousPrint ?? debugPrintThrottled;
    FlutterError.onError = _previousFlutterError;
    PlatformDispatcher.instance.onError = _previousPlatformError;
  }

  static final _email = RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+');
  // JSON Web Tokens (Supabase access tokens) and long opaque secrets.
  static final _jwt = RegExp(
    r'eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}',
  );
  static final _bearer = RegExp(r'(Bearer\s+)[A-Za-z0-9._~+/=-]{12,}');
  static final _windowsUser = RegExp(
    r'([A-Za-z]:[\\/]+Users[\\/]+)[^\\/\s"]+',
    caseSensitive: false,
  );
  static final _unixUser = RegExp(r'(/(?:home|Users)/)[^/\s"]+');

  /// [message] without personal details: the user's home folder (and so the
  /// account name in it) becomes `~`, e-mail addresses and tokens are
  /// replaced by a placeholder.
  static String redact(String message, {Iterable<String> homeFolders = const []}) {
    var out = message;
    for (final home in homeFolders) {
      out = out.replaceAll(home, '~');
      out = out.replaceAll(home.replaceAll(r'\', '/'), '~');
    }
    return out
        .replaceAllMapped(_windowsUser, (m) => '${m[1]}<user>')
        .replaceAllMapped(_unixUser, (m) => '${m[1]}<user>')
        .replaceAll(_jwt, '<token>')
        .replaceAllMapped(_bearer, (m) => '${m[1]}<token>')
        .replaceAll(_email, '<email>');
  }
}

/// Provides the app's diagnostic log. main.dart overrides it with the log
/// it started before the first frame; elsewhere (tests) it drops everything.
final appLogProvider = Provider<AppLog>((ref) => AppLog.none);

/// Provides the action behind "Open log folder" in Settings → About: opens
/// the folder in the system file manager and reports whether that worked.
/// main.dart supplies the desktop implementation; the default does nothing.
final openLogFolderProvider = Provider<Future<bool> Function(String folder)>(
  (ref) => (folder) async => false,
);
