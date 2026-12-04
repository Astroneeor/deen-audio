// Web only: imported through platform_web.dart, never directly.
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import '../../storage/blob_backend.dart';

/// `window.deenWeb`, defined by web/deen_web.js (see the list at its top).
/// Null if that script did not load.
@JS('deenWeb')
external DeenWebJs? get deenWeb;

extension type DeenWebJs._(JSObject _) implements JSObject {
  external JSPromise<FilesJs?> openFiles();
  external JSArray<JSNumber> safeArea();
  external set onSafeArea(JSFunction? callback);
  external bool get updateReady;
  external set onUpdateReady(JSFunction? callback);
  external void applyUpdate();
}

@JS('history.go')
external void _historyGo(int delta);

/// Goes back [steps] entries in the browser's history, as its back button
/// does; the page hears of the new URL afterwards.
void browserHistoryBack(int steps) => _historyGo(-steps);

extension type FilesJs._(JSObject _) implements JSObject {
  external String get kind;
  external JSPromise<JSString> list();
  external JSPromise<JSUint8Array?> read(String key);
  external JSPromise<JSAny?> append(String key, JSUint8Array data);
  external JSPromise<JSAny?> remove(String key);
}

/// [BlobBackend] on the browser storage opened by deen_web.js: OPFS where
/// the browser can write to it from the page, otherwise IndexedDB.
class JsBlobBackend implements BlobBackend {
  JsBlobBackend(this._files);

  final FilesJs _files;

  @override
  String get kind => _files.kind;

  @override
  Future<Map<String, int>> list() async {
    final json = (await _files.list().toDart).toDart;
    return (jsonDecode(json) as Map<String, dynamic>).map(
      (key, size) => MapEntry(key, (size as num).toInt()),
    );
  }

  @override
  Future<Uint8List?> read(String key) async =>
      (await _files.read(key).toDart)?.toDart;

  @override
  Future<void> append(String key, Uint8List data) =>
      _files.append(key, data.toJS).toDart;

  @override
  Future<void> remove(String key) => _files.remove(key).toDart;
}

/// `navigator.geolocation`; absent in an insecure context.
@JS('navigator.geolocation')
external GeolocationJs? get _geolocation;

extension type GeolocationJs._(JSObject _) implements JSObject {
  external void getCurrentPosition(
    JSFunction success,
    JSFunction error,
    GeoOptionsJs options,
  );
}

extension type GeoOptionsJs._(JSObject _) implements JSObject {
  external factory GeoOptionsJs({
    bool enableHighAccuracy,
    int timeout,
    int maximumAge,
  });
}

extension type GeoPositionJs._(JSObject _) implements JSObject {
  external GeoCoordsJs get coords;
}

extension type GeoCoordsJs._(JSObject _) implements JSObject {
  external double get latitude;
  external double get longitude;
}

/// Asks the browser where the device is (it asks the user first). Coarse
/// accuracy is enough for prayer times. Null when refused, unsupported or
/// not answered within 20 seconds.
Future<({double latitude, double longitude})?> browserPosition() {
  final done = Completer<({double latitude, double longitude})?>();
  void finish(({double latitude, double longitude})? value) {
    if (!done.isCompleted) done.complete(value);
  }

  try {
    final geo = _geolocation;
    if (geo == null) return Future.value(null);
    geo.getCurrentPosition(
      ((GeoPositionJs p) {
        finish((latitude: p.coords.latitude, longitude: p.coords.longitude));
      }).toJS,
      ((JSAny? _) {
        finish(null);
      }).toJS,
      GeoOptionsJs(
        enableHighAccuracy: false,
        timeout: 20000,
        maximumAge: 600000,
      ),
    );
  } catch (_) {
    finish(null);
  }
  return done.future;
}

/// The browser's file storage, or memory when it offers none (private
/// windows in some browsers): files then last until the tab is closed.
Future<BlobBackend> openBrowserBlobBackend() async {
  try {
    final files = await deenWeb?.openFiles().toDart;
    if (files != null) return JsBlobBackend(files);
  } catch (_) {
    // Fall through: the app still works, it just keeps no files.
  }
  return MemoryBlobBackend();
}
