import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/downloads/providers/download_providers.dart';
import '../features/quran/providers/qf_providers.dart';
import '../features/settings/providers/settings_providers.dart';
import 'router.dart';

/// Root application widget. Uses [MaterialApp.router] with go_router.
class DeenAudioApp extends ConsumerWidget {
  const DeenAudioApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Bring the download service up at launch: it marks downloads left
    // unfinished by the last session as paused (starting nothing) and keeps
    // the Library in step with finished downloads. Failures are logged.
    startDownloadService(ref);
    // Downloaded Quran.com resources must be re-synced weekly (their terms);
    // nothing happens unless some were downloaded and a week has passed.
    startQfWeeklySync(ref);
    return MaterialApp.router(
      title: 'Deen Audio',
      theme: AppTheme.manuscript,
      darkTheme: AppTheme.night,
      themeMode: ref.watch(themeChoiceProvider).mode,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
