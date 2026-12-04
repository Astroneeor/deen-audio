/// Keeps the database file private to the user's account where the platform
/// has file permissions (Linux, macOS). A no-op on Windows and on the web.
///
/// `restrictAppDatabaseFiles()` is safe to call from anywhere, any number of
/// times: from the connection factory right after the file is opened, and
/// (as it is today) before the sync session is written or restored.
library;

export 'private_files_stub.dart'
    if (dart.library.io) 'private_files_io.dart';
