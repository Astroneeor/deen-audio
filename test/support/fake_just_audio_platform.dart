import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for just_audio's native side on its method and event channels,
/// so the real `JustAudioEngine` (and the real just_audio) can be driven in
/// a test. Records every call made to a player.
class FakeJustAudioPlatform {
  static const _main = MethodChannel('com.ryanheise.just_audio.methods');

  /// Calls made to the player, in order (set-up calls such as setVolume
  /// included).
  final calls = <MethodCall>[];

  /// When set, the platform's `load` fails with it.
  PlatformException? loadError;

  /// When set, the playback event channel reports it as soon as it is
  /// listened to, as a backend does for a failure it has no reply for.
  PlatformException? eventError;

  final _ids = <String>{};
  MockStreamHandlerEventSink? _events;

  TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// Calls with [method], in order.
  List<MethodCall> callsTo(String method) => [
    for (final c in calls)
      if (c.method == method) c,
  ];

  /// The playlist edits sent to the backend, in order.
  List<MethodCall> get edits => [
    for (final c in calls)
      if (c.method.startsWith('concatenating')) c,
  ];

  void install() {
    _messenger.setMockMethodCallHandler(_main, (call) async {
      if (call.method == 'init') _initPlayer((call.arguments as Map)['id']);
      return <String, dynamic>{};
    });
  }

  void uninstall() {
    _messenger.setMockMethodCallHandler(_main, null);
    for (final id in _ids) {
      _messenger.setMockMethodCallHandler(_playerChannel(id), null);
      _messenger.setMockStreamHandler(_eventChannel(id), null);
      _messenger.setMockStreamHandler(_dataChannel(id), null);
    }
  }

  MethodChannel _playerChannel(String id) =>
      MethodChannel('com.ryanheise.just_audio.methods.$id');
  EventChannel _eventChannel(String id) =>
      EventChannel('com.ryanheise.just_audio.events.$id');
  EventChannel _dataChannel(String id) =>
      EventChannel('com.ryanheise.just_audio.data.$id');

  void _initPlayer(Object? id) {
    id as String;
    _ids.add(id);
    _messenger.setMockStreamHandler(
      _eventChannel(id),
      MockStreamHandler.inline(
        onListen: (_, events) {
          _events = events;
          final error = eventError;
          if (error != null) {
            events.error(
              code: error.code,
              message: error.message,
              details: error.details,
            );
          }
        },
      ),
    );
    _messenger.setMockStreamHandler(
      _dataChannel(id),
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    _messenger.setMockMethodCallHandler(_playerChannel(id), (call) async {
      calls.add(call);
      if (call.method != 'load') return <String, dynamic>{};
      final error = loadError;
      if (error != null) {
        // After the event channel has had its say.
        await Future<void>.delayed(const Duration(milliseconds: 1));
        throw error;
      }
      _events?.success(_ready((call.arguments as Map)['initialIndex']));
      return <String, dynamic>{'duration': null};
    });
  }

  Map<String, dynamic> _ready(Object? index) => {
    'processingState': 3,
    'updateTime': 0,
    'updatePosition': 0,
    'bufferedPosition': 0,
    'duration': null,
    'currentIndex': index ?? 0,
  };
}
