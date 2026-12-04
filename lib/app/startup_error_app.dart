import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/database/connection/database_name.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/sakina_tokens.dart';

/// Shown instead of the app when the database cannot be opened at startup:
/// the error and where the database file lives. Nothing else is started.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({
    super.key,
    required this.error,
    this.databasePath,
    this.logFolder,
  });

  final Object error;

  /// Full path of the database file, when it could be worked out.
  final String? databasePath;

  /// Folder of the diagnostic log, when one is being written.
  final String? logFolder;

  @override
  Widget build(BuildContext context) {
    final where =
        databasePath ??
        (kIsWeb
            ? "in this browser's storage for this site"
            : '$databaseFileName in the app-support folder for Deen Audio');
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Deen Audio',
      theme: AppTheme.manuscript,
      darkTheme: AppTheme.night,
      themeMode: ThemeMode.system,
      home: Builder(
        builder: (context) => Scaffold(
          backgroundColor: context.sk.bg,
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Deen Audio couldn't start",
                      style: TextStyle(
                        color: context.sk.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Its database could not be opened.',
                      style: TextStyle(color: context.sk.textMuted),
                    ),
                    const SizedBox(height: 16),
                    SelectableText(
                      '$error',
                      style: TextStyle(
                        color: context.sk.textMuted,
                        fontSize: 13,
                        // A bundled family: a generic name such as
                        // 'monospace' is not one, and on web an unknown
                        // family is fetched from a font CDN.
                        fontFamily: SakinaType.text,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SelectableText(
                      kIsWeb
                          ? 'The database is $where. Check that the browser '
                                'is not in a private window and that site '
                                'storage is allowed, then reload the page.'
                          : 'The database is $where. Check that this folder '
                                'exists and is writable, and that the disk is '
                                'not full, then restart the app.',
                      style: TextStyle(color: context.sk.textMuted),
                    ),
                    if (logFolder != null) ...[
                      const SizedBox(height: 16),
                      SelectableText(
                        'A diagnostic log (deen_audio.log) is in $logFolder. '
                        'Attach it when reporting this problem.',
                        style: TextStyle(color: context.sk.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
