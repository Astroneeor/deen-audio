import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

import 'database_name.dart';

/// Completes with the storage drift chose once the database has been opened
/// (the name of a `WasmStorageImplementation`, e.g. `sharedIndexedDb`).
final _storageMode = Completer<String>();

/// Where the browser keeps the database, known after the first query.
Future<String> webDatabaseStorageMode() => _storageMode.future;

// Content hashes of the two files, passed by tool/build_web.sh. They go into
// the URLs so the service worker of an older release never answers with its
// own copy (see web/sw.js); empty in `flutter run`.
const _wasmHash = String.fromEnvironment('SQLITE3_WASM_HASH');
const _workerHash = String.fromEnvironment('DRIFT_WORKER_HASH');

Uri _versioned(String file, String hash) =>
    Uri.parse(hash.isEmpty ? file : '$file?v=$hash');

/// Opens the database in the browser through sqlite3.wasm. drift picks the
/// best storage the browser offers (OPFS from a worker, else IndexedDB, else
/// memory). `sqlite3.wasm` and `drift_worker.js` sit next to index.html; both
/// are produced by tool/build_web.sh and are not committed.
QueryExecutor openWebConnection() {
  return LazyDatabase(() async {
    final result = await WasmDatabase.open(
      databaseName: webDatabaseName,
      sqlite3Uri: _versioned('sqlite3.wasm', _wasmHash),
      driftWorkerUri: _versioned('drift_worker.js', _workerHash),
    );
    if (!_storageMode.isCompleted) {
      _storageMode.complete(result.chosenImplementation.name);
    }
    return result.resolvedExecutor;
  });
}
