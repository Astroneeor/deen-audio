import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/downloads/providers/download_providers.dart';
import '../features/library/providers/playback_history.dart';
import '../features/quran/providers/quran_providers.dart';
import '../features/settings/providers/settings_providers.dart';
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
    // Record plays (recently played) and measured durations.
    ref.watch(playbackHistoryProvider);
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
