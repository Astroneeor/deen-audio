import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/downloads/providers/download_providers.dart';
import '../features/settings/providers/appearance_providers.dart';
import '../features/prayer/providers/athan_providers.dart';
import '../features/settings/providers/settings_providers.dart';
import '../shared/widgets/star_specks.dart';
import '../shared/widgets/desktop_shell_host.dart';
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
    final choice = ref.watch(themeChoiceProvider);
    // Prayer alerts run while the app is open (in a window or the tray).
    startAthanAlerts(ref, openPrayerScreen: () => router.go(AppRoutes.prayer));
    return MaterialApp.router(
      title: 'Deen Audio',
      theme: AppTheme.manuscript,
      // Layl is a dark theme; following the system uses night for dark.
      darkTheme: choice == ThemeChoice.layl ? AppTheme.layl : AppTheme.night,
      themeMode: choice.mode,
      routerConfig: router,
      builder: (context, child) => DesktopShellHost(
        child: SakinaTexture(
          specks: ref.watch(starSpecksProvider),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
