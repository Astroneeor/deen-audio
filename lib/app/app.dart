import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/platform/web_host_scope.dart';
import '../core/theme/app_theme.dart';
import '../features/account/ui/account_sync_scope.dart';
import '../features/downloads/providers/download_providers.dart';
import '../features/settings/providers/appearance_providers.dart';
import '../features/prayer/providers/athan_providers.dart';
import '../features/library/providers/playback_history.dart';
import '../features/quran/providers/quran_providers.dart';
import '../features/quran/providers/qf_providers.dart';
import '../features/settings/providers/settings_providers.dart';
import '../shared/layout/compact_dialogs.dart';
import '../shared/widgets/star_specks.dart';
import '../shared/widgets/desktop_shell_host.dart';
import 'router.dart';

/// Root application widget. Uses [MaterialApp.router] with go_router.
class DeenAudioApp extends ConsumerStatefulWidget {
  const DeenAudioApp({super.key});

  @override
  ConsumerState<DeenAudioApp> createState() => _DeenAudioAppState();
}

class _DeenAudioAppState extends ConsumerState<DeenAudioApp> {
  @override
  void initState() {
    super.initState();
    // Seed (or check) the Quran once the first frame is up, so the first
    // visit to the reader does not wait for it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(quranInitProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Bring the download service up at launch: it marks downloads left
    // unfinished by the last session as paused (starting nothing) and keeps
    // the Library in step with finished downloads. Failures are logged.
    startDownloadService(ref);
    final choice = ref.watch(themeChoiceProvider);
    // Prayer alerts run while the app is open (in a window or the tray).
    startAthanAlerts(ref, openPrayerScreen: () => router.go(AppRoutes.prayer));
    // Record plays (recently played) and measured durations.
    ref.watch(playbackHistoryProvider);
    // Downloaded Quran.com resources must be re-synced weekly (their terms);
    // nothing happens unless some were downloaded and a week has passed.
    startQfWeeklySync(ref);
    return MaterialApp.router(
      title: 'Deen Audio',
      theme: AppTheme.manuscript,
      // Layl is a dark theme; following the system uses night for dark.
      darkTheme: choice == ThemeChoice.layl ? AppTheme.layl : AppTheme.night,
      themeMode: choice.mode,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      // Desktop window/tray host, the web app's safe areas and update line
      // (nothing on desktop), star-speck texture, and the optional account
      // scope (restores a saved session and syncs in the background; does
      // nothing without a server or an account). On a phone, dialogs take
      // the window's width.
      builder: (context, child) => DesktopShellHost(
        child: WebHostScope(
          child: SakinaTexture(
            specks: ref.watch(starSpecksProvider),
            child: AccountSyncScope(
              child: CompactDialogs(child: child ?? const SizedBox.shrink()),
            ),
          ),
        ),
      ),
    );
  }
}
