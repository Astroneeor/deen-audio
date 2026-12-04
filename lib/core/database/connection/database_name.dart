/// File name of the database inside the app-support directory (desktop).
/// While the app runs a `deen_audio.sqlite-wal` file sits beside it
/// (write-ahead log); a copy or backup of the database must take both, or be
/// made while the app is closed.
/// Kept apart from the connection factories so platform-neutral code can
/// name the file without importing dart:io or dart:ffi.
const databaseFileName = 'deen_audio.sqlite';

/// Name of the database in the browser's storage (web).
const webDatabaseName = 'deen_audio';
