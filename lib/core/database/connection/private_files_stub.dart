/// Web: the database lives in the browser's own storage for this site;
/// there are no file permissions to set.
Future<void> restrictDatabaseFiles(String databasePath) async {}

/// See [restrictDatabaseFiles].
Future<void> restrictAppDatabaseFiles() async {}
