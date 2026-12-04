// Web only: imported through platform_web.dart, never directly.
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
