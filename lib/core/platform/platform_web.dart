// The browser half of the platform seam; see platform_io.dart.
import 'dart:js_interop';

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';

import '../database/connection/web_connection.dart';
import '../logging/app_log.dart';
import '../storage/blob_file_store.dart';
import '../storage/file_store.dart';
import 'platform_capabilities.dart';
import 'web/web_bridge.dart';
import 'web_host.dart';

/// just_audio_web registers itself with the plugin registrant.
bool initAudioBackend() => true;

/// SQLite compiled to WebAssembly, stored by the browser.
QueryExecutor openPlatformConnection() => openWebConnection();

/// App-owned files in OPFS or IndexedDB (memory if the browser has neither).
Future<FileStore> openPlatformFileStore() async =>
    BlobFileStore.open(await openBrowserBlobBackend());

/// There is no file to point the user at.
Future<String?> platformDatabasePath() async => null;

/// Which browser storage drift picked; call after the database is open.
Future<DatabaseStorage?> platformDatabaseStorage() async =>
    describeWebStorage(await webDatabaseStorageMode());

/// No data folder to move and no log file: the browser console has the
/// messages.
Future<(AppLog, Object?)> startPlatformLog() async => (AppLog.none, null);

/// Nothing ever moved in a browser.
Future<String Function(String path)> platformPathRelocator() async =>
    (String path) => path;

/// A browser has no file manager to open.
Future<bool> openPlatformFolder(String folder) async => false;

/// The browser's geolocation, after its own permission prompt; null when
/// refused, unavailable or timed out.
Future<DevicePosition?> platformCurrentPosition() => browserPosition();

/// Safe-area insets and the "update ready" flag, kept current by the page,
/// and the browser's history to go back in.
WebHost platformWebHost() {
  final js = deenWeb;
  if (js == null) return WebHost(historyBack: browserHistoryBack);
  EdgeInsets read() {
    final v = [for (final n in js.safeArea().toDart) n.toDartDouble];
    return v.length == 4
        ? EdgeInsets.fromLTRB(v[3], v[0], v[1], v[2])
        : EdgeInsets.zero;
  }

  final safeArea = ValueNotifier<EdgeInsets>(read());
  final updateReady = ValueNotifier<bool>(js.updateReady);
  js.onSafeArea = (() {
    safeArea.value = read();
  }).toJS;
  js.onUpdateReady = (() {
    updateReady.value = true;
  }).toJS;
  return WebHost(
    safeArea: safeArea,
    updateReady: updateReady,
    applyUpdate: () => js.applyUpdate(),
    historyBack: browserHistoryBack,
  );
}
