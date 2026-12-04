import 'package:deen_audio/core/logging/app_log.dart';
import 'package:deen_audio/core/theme/app_theme.dart';
import 'package:deen_audio/features/settings/ui/log_folder_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sink implements LogSink {
  @override
  void write(String line) {}
}

Future<void> _pump(
  WidgetTester tester, {
  required AppLog log,
  Future<bool> Function(String)? open,
}) => tester.pumpWidget(
  ProviderScope(
    overrides: [
      appLogProvider.overrideWithValue(log),
      if (open != null) openLogFolderProvider.overrideWithValue(open),
    ],
    child: MaterialApp(
      theme: AppTheme.night,
      home: const Scaffold(body: LogFolderTile()),
    ),
  ),
);

void main() {
  const folder = '/home/u/.local/share/dev.neeorlab.deen_audio/logs';

  testWidgets('opens the log folder', (tester) async {
    final opened = <String>[];
    await _pump(
      tester,
      log: AppLog(_Sink(), folder: folder),
      open: (f) async {
        opened.add(f);
        return true;
      },
    );

    await tester.tap(find.text('Open log folder'));
    await tester.pump();

    expect(opened, [folder]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('copies the path when the file manager cannot be started', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await _pump(
      tester,
      log: AppLog(_Sink(), folder: folder),
      open: (_) async => false,
    );

    await tester.tap(find.text('Open log folder'));
    await tester.pump();

    expect(copied, folder);
    expect(find.textContaining('Path copied'), findsOneWidget);
  });

  testWidgets('shows nothing when no log file is written', (tester) async {
    await _pump(tester, log: AppLog.none);
    expect(find.text('Open log folder'), findsNothing);
  });
}
