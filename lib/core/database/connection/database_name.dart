/// File name of the database inside the app-support directory (desktop).
/// Kept apart from the connection factories so platform-neutral code can
/// name the file without importing dart:io or dart:ffi.
const databaseFileName = 'deen_audio.sqlite';

/// Name of the database in the browser's storage (web).
const webDatabaseName = 'deen_audio';
