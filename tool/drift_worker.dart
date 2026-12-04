import 'package:drift/wasm.dart';

/// The worker drift runs SQLite in on web (shared between tabs where the
/// browser allows). Compiled to web/drift_worker.js by tool/build_web.sh.
void main() {
  WasmDatabase.workerMainForOpen();
}
