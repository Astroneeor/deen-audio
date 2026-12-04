import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/platform/platform_capabilities.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/features/downloads/data/download_models.dart';
import 'package:deen_audio/features/downloads/providers/download_actions.dart';
import 'package:deen_audio/features/downloads/providers/download_providers.dart';
import 'package:deen_audio/features/prayer/data/alert_sounds.dart';
import 'package:deen_audio/features/prayer/data/athan_controller.dart';
import 'package:deen_audio/features/prayer/data/prayer_alert_settings.dart';
import 'package:deen_audio/features/prayer/providers/athan_providers.dart';
import 'package:deen_audio/features/prayer/providers/athan_settings_providers.dart';
import 'package:deen_audio/features/prayer/ui/alerts_need_app_note.dart';
import 'package:deen_audio/features/prayer/ui/athan_settings_tiles.dart';
import 'package:deen_audio/features/prayer/ui/athan_sound_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recording_settings_repository.dart';

class _Device implements DeviceSettingsRepository {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Actions implements DownloadActions {
  final downloaded = <String>[];
  @override
  Future<void> downloadFile(String fileId) async => downloaded.add(fileId);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Controller implements AthanController {
  final calls = <String>[];
  @override
  Future<void> preview() async => calls.add('preview');
  @override
  Future<void> stop() async => calls.add('stop');
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late RecordingSettingsRepository settings;
  late _Device device;
  late _Actions actions;
  late _Controller controller;

  Future<void> pump(
    WidgetTester tester, {
    AthanSource source = AthanSource.none,
    List<DownloadItem> items = const [],
    PlatformCapabilities capabilities = PlatformCapabilities.desktop,
  }) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settings),
        platformCapabilitiesProvider.overrideWithValue(capabilities),
        deviceSettingsRepositoryProvider.overrideWithValue(device),
        downloadActionsProvider.overrideWithValue(actions),
        athanControllerProvider.overrideWithValue(controller),
        athanSourceProvider.overrideWith((ref) async => source),
        athanPlayingProvider.overrideWith((ref) => Stream.value(false)),
        downloadItemsProvider.overrideWith((ref) => Stream.value(items)),
        athanFilePickerProvider
            .overrideWithValue(() async => '/home/me/athan.mp3'),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(children: [
              AlertsNeedAppNote(),
              AthanSoundTile(),
              PrayerReminderTile(),
              ResumeAfterAthanTile(),
              QuietHoursTile(),
            ]),
          ),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();
  }

  PrayerAlertSettings saved() => PrayerAlertSettings.fromJson(
      settings.values[prayerAlertsKey] as Map<String, dynamic>);

  setUp(() {
    settings = RecordingSettingsRepository();
    device = _Device();
    actions = _Actions();
    controller = _Controller();
  });

  testWidgets('states plainly that alerts need the app running',
      (tester) async {
    await pump(tester);
    expect(find.textContaining('need Deen Audio running'), findsOneWidget);
    expect(find.textContaining('in the tray'), findsOneWidget);
  });

  testWidgets('in a browser the note speaks of neither tray nor computer',
      (tester) async {
    await pump(
      tester,
      capabilities: const PlatformCapabilities.web(keyboard: false),
    );
    expect(
      find.textContaining('Alerts sound only while Deen Audio is open'),
      findsOneWidget,
    );
    expect(find.text('No chime or athan during these hours'), findsOneWidget);
    expect(find.textContaining('tray'), findsNothing);
    expect(find.textContaining('computer'), findsNothing);
    expect(find.textContaining('when it wakes'), findsNothing);
  });

  testWidgets('offers the CC0 download until an athan is available',
      (tester) async {
    await pump(tester);
    expect(find.textContaining('the chime plays instead'), findsOneWidget);
    await tester.tap(find.textContaining('Download athan'));
    expect(actions.downloaded, [athanFileId]);
    expect(find.text('Preview'), findsNothing);
  });

  testWidgets('while downloading shows progress, not the button',
      (tester) async {
    await pump(tester, items: [
      const DownloadItem(
        fileId: athanFileId,
        packId: athanPackId,
        status: DownloadStatus.running,
        relativePath: 'audio/athan-commons-cc0/athan.mp3',
        bytesDone: 5,
        bytesTotal: 10,
      ),
    ]);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.textContaining('Download athan'), findsNothing);
  });

  testWidgets('downloaded: credits it and previews', (tester) async {
    await pump(tester, source: AthanSource.downloaded);
    expect(find.textContaining('Adam-synagda · CC0'), findsOneWidget);
    await tester.tap(find.text('Preview'));
    expect(controller.calls, ['preview']);
  });

  testWidgets('a picked file is kept on this device', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Choose a file…'));
    await tester.pump();
    expect(device.values[customAthanFileKey], '/home/me/athan.mp3');
    expect(find.text('Forget my file'), findsOneWidget);
  });

  testWidgets('reminder, resume and quiet hours are saved', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Off'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 min before').last);
    await tester.pumpAndSettle();
    expect(saved().reminderMinutes, 10);

    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    expect(saved().resumeAfterAthan, isFalse);

    await tester.tap(find.byType(Switch).last);
    await tester.pump();
    expect(saved().quietHours.enabled, isTrue);
    expect(find.text('22:00'), findsOneWidget);
    expect(find.text('05:00'), findsOneWidget);
  });
}
