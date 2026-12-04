import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/startup_error_app.dart';
import 'app/startup_state.dart';
// initAudioBackend comes from the platform seam below (it has no desktop
// audio backend to register in a browser).
import 'core/audio/audio_handler.dart' hide initAudioBackend;
import 'core/audio/audio_player_service.dart';
import 'core/audio/playback_persistence.dart';
import 'core/audio/playback_store.dart';
import 'core/database/app_database.dart';
import 'core/database/connection/private_files.dart';
import 'core/database/device_settings_repository.dart';
import 'core/database/legacy_cleanup.dart';
import 'core/desktop/desktop_providers.dart';
import 'core/desktop/desktop_startup.dart';
import 'core/database/settings_repository.dart';
import 'core/logging/app_log.dart';
import 'core/providers/foundation_providers.dart';
import 'core/platform/platform_capabilities.dart';
import 'core/platform/platform_io.dart'
    if (dart.library.js_interop) 'core/platform/platform_web.dart';
import 'core/platform/web_host.dart';
import 'core/storage/file_store.dart';
import 'core/sync/auth_session.dart';
import 'core/sync/sync_stamper.dart';
import 'features/settings/data/content_licences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 0. Put the data folder of v0.1.0 (template identifiers) where this
  //    version looks for it, then start the log file. A release build has
  //    no console, so every later step leaves a line there. (Neither exists
  //    in a browser.) This must stay ahead of step 1: the database opens
  //    whatever file is in the folder at that moment.
  final (log, moveError) = await startPlatformLog();

  // 1. Open the SQLite database. It is required: if it cannot be opened, a
  //    plain error screen is shown and nothing else starts, rather than
  //    running without its data.
  final _Foundation foundation;
  try {
    if (moveError != null) throw moveError;
    foundation = await _openFoundation();
    log.info('startup: database open');
    // The file (and its write-ahead log) exists now: keep other accounts on
    // this computer out of it (Linux, macOS). Not awaited; sign-in awaits the
    // same call before it stores a session.
    unawaited(restrictAppDatabaseFiles());
  } catch (e, st) {
    log.error('startup: database', e, st);
    runApp(
      StartupErrorApp(
        error: e,
        databasePath: await _databasePath(),
        logFolder: log.folder,
      ),
    );
    return;
  }

  // 1b. Remove files left by pre-SQLite versions. Not awaited, and it never
  //     throws (failures are logged and retried next launch), so it cannot
  //     delay or break startup.
  unawaited(
    runLegacyCleanupOnce(
      device: DeviceSettingsRepository(foundation.db),
      appSupport: foundation.files,
    ),
  );

  // 2. Register the just_audio backend for Linux/Windows (libmpv; nothing to
  //    do in a browser). Must happen before the handler creates its player.
  final audioReady = initAudioBackend();
  log.info('startup: audio backend ${audioReady ? 'ok' : 'unavailable'}');

  // 3. Build the audio handler now and put the saved volume, speed,
  //    shuffle, repeat and last session on it, so the first frame already
  //    shows them (the session's file opens in the background, paused).
  final audioHandler = DeenAudioHandler();
  await _restorePlayback(audioHandler, foundation.playback, foundation.files);

  // 4. Put the window back where it was and read the sidebar / tray
  //    preferences, before the first frame (the window is shown on it).
  final desktop = await prepareDesktop(DeviceSettingsRepository(foundation.db));
  log.info('startup: window ${desktop.window == null ? 'unmanaged' : 'ready'}');

  registerContentLicences();
  runApp(
    ProviderScope(
      overrides: [
        audioHandlerProvider.overrideWithValue(audioHandler),
        appDatabaseProvider.overrideWithValue(foundation.db),
        authSessionProvider.overrideWithValue(foundation.session),
        fileStoreProvider.overrideWithValue(foundation.files),
        desktopStartupProvider.overrideWithValue(desktop),
        appLogProvider.overrideWithValue(log),
        openLogFolderProvider.overrideWithValue(openPlatformFolder),
        databaseStorageProvider.overrideWithValue(foundation.storage),
        webHostProvider.overrideWithValue(platformWebHost()),
        deviceLocatorProvider.overrideWithValue(platformCurrentPosition),
        ...foundation.startup.overrides(),
      ],
      child: const DeenAudioApp(),
    ),
  );

  // The release smoke tests wait for this line (see release.yml).
  unawaited(
    WidgetsBinding.instance.waitUntilFirstFrameRasterized.then(
      (_) => log.info('startup: first frame'),
    ),
  );

  // 5. Register OS media controls (Linux MPRIS via audio_service_mpris,
  //    Windows SMTC via audio_service_win, macOS Now Playing built in) after
  //    the first frame is on its way: D-Bus / SMTC can be slow, and the
  //    handler already works in-app without them.
  unawaited(_connectMediaControls(audioHandler));
}

typedef _Foundation = ({
  AppDatabase db,
  AccountAuthSession session,
  FileStore files,
  DatabaseStorage? storage,
  StartupState startup,
  PlaybackStore playback,
});

/// Opens the database, reads (or creates) this installation's device id,
/// opens the file store (the app-support directory; browser storage on web)
/// and reads the saved appearance settings (theme, Quran font size) for the
/// first frame.
Future<_Foundation> _openFoundation() async {
  final db = AppDatabase(openPlatformConnection());
  try {
    // The connection is lazy: this first query is what opens the file.
    final deviceId = await DeviceSettingsRepository(db).deviceId();
    final files = await openPlatformFileStore();
    final session = LocalAuthSession(deviceId: deviceId);
    final settings = SettingsRepository(db, SyncStamper(session: session));
    return (
      db: db,
      // Signed out until the account controller restores a saved session.
      session: AccountAuthSession(deviceId: deviceId),
      files: files,
      storage: await platformDatabaseStorage(),
      startup: await StartupState.read(settings),
      playback: PlaybackStore(settings, DeviceSettingsRepository(db)),
    );
  } catch (e) {
    debugPrint('Could not open the Deen Audio database: $e');
    await db.close().catchError((_) {});
    rethrow;
  }
}

/// Full path of the database file, or null if the app-support directory
/// cannot be resolved either (and on web, where there is no file).
Future<String?> _databasePath() async {
  try {
    return await platformDatabasePath();
  } catch (_) {
    return null;
  }
}

/// Applies the saved playback preferences, restores the last session paused
/// and starts saving changes. Never throws: playback state is a convenience.
Future<void> _restorePlayback(
  DeenAudioHandler handler,
  PlaybackStore store,
  FileStore files,
) async {
  final persistence = PlaybackPersistence(
    handler,
    store,
    fileExists: files.existsAt,
    // Downloaded tracks in a session saved by v0.1.0 point into the data
    // folder it used, which step 0 moved.
    relocate: await platformPathRelocator(),
  );
  try {
    await persistence.applyPrefs();
    final session = await persistence.loadSession();
    if (session != null) unawaited(persistence.restore(session));
  } catch (e) {
    debugPrint('Could not restore playback: $e');
  }
  persistence.start();
}

/// OS media controls are optional: if the platform side fails (e.g. no D-Bus
/// session bus on Linux) the handler keeps working in-app.
Future<void> _connectMediaControls(DeenAudioHandler handler) async {
  try {
    await AudioService.init<DeenAudioHandler>(
      builder: () => handler,
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.deenaudio.channel.audio',
        androidNotificationChannelName: 'Deen Audio',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
      ),
    );
  } catch (e) {
    debugPrint('OS media controls unavailable: $e');
  }
}
