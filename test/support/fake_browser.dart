// A browser's history for route tests: it records what the app reports to
// the engine (a new entry, or the current one replaced), and its back
// button delivers the entry below to the app, as the web engine does.
import 'package:deen_audio/core/platform/web_host.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeBrowser {
  FakeBrowser(this._tester) {
    _tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.navigation,
      _onReport,
    );
    addTearDown(
      () => _tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.navigation,
        null,
      ),
    );
  }

  final WidgetTester _tester;
  final _entries = <({String url, Object? state})>[];
  var _index = -1;

  /// Whether back went past the app's first entry (to the page before it).
  bool left = false;

  /// The entries up to the current one, oldest first.
  List<String> get history => [
    for (final e in _entries.take(_index + 1)) e.url,
  ];

  /// The entries the forward button would go to.
  List<String> get forward => [
    for (final e in _entries.skip(_index + 1)) e.url,
  ];

  /// Gives the app this browser: pass to the harness as `extra`.
  List<Override> get overrides => [
    webHostProvider.overrideWithValue(WebHost(historyBack: _appBack)),
  ];

  Future<Object?> _onReport(MethodCall call) async {
    if (call.method != 'routeInformationUpdated') return null;
    final args = call.arguments as Map;
    final entry = (url: args['uri'] as String, state: args['state']);
    if (args['replace'] == true && _index >= 0) {
      _entries[_index] = entry;
    } else {
      _entries
        ..removeRange(_index + 1, _entries.length)
        ..add(entry);
      _index++;
    }
    return null;
  }

  /// `history.go(-steps)` from the app: the URL arrives later.
  void _appBack(int steps) => Future<void>(() => _go(-steps));

  Future<void> _go(int delta) async {
    final to = _index + delta;
    if (to < 0) {
      left = true;
      return;
    }
    if (to >= _entries.length) return;
    _index = to;
    final entry = _entries[to];
    await _tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      SystemChannels.navigation.codec.encodeMethodCall(
        MethodCall('pushRouteInformation', {
          'location': entry.url,
          'state': entry.state,
        }),
      ),
      (_) {},
    );
  }

  /// The browser's back button (the system back gesture in the phone app).
  Future<void> back() async {
    await _go(-1);
    await _pump();
  }

  /// The browser's forward button.
  Future<void> goForward() async {
    await _go(1);
    await _pump();
  }

  Future<void> _pump() async {
    for (var i = 0; i < 6; i++) {
      await _tester.pump(const Duration(milliseconds: 100));
    }
  }
}
