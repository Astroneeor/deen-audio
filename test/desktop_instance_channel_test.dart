import 'package:deen_audio/core/desktop/desktop_shell.dart';
import 'package:deen_audio/core/desktop/instance_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_desktop_window.dart';

class _Player implements ShellPlayer {
  @override
  void playPause() {}
  @override
  void next() {}
  @override
  void previous() {}
}

/// Delivers [method] the way the native runner does.
Future<void> _fromRunner(String method) async {
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
        InstanceChannel.channelName,
        const StandardMethodCodec().encodeMethodCall(MethodCall(method)),
        (_) {},
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeDesktopWindow window;
  late FakeTrayPort tray;
  late DesktopShell shell;
  late InstanceChannel channel;

  setUp(() async {
    window = FakeDesktopWindow();
    tray = FakeTrayPort();
    shell = DesktopShell(window: window, tray: tray, player: _Player());
    await shell.start(keepInTray: true);
    channel = InstanceChannel()
      ..listen(onActivate: shell.showWindow, onQuit: shell.quit);
  });
  tearDown(() => channel.dispose());

  test('a second launch brings the tray-hidden window back', () async {
    window.onClose();
    await shell.idle;
    expect(window.visible, isFalse);

    await _fromRunner('activate');
    await shell.idle;

    expect(window.visible, isTrue);
    expect(window.calls.last, 'show');
    expect(tray.entry('toggleWindow').label, 'Hide Deen Audio');
    expect(window.destroyed, isFalse);
  });

  test('an OS request to close really quits, even with the tray on', () async {
    await _fromRunner('quit');
    await shell.idle;

    expect(tray.disposed, isTrue);
    expect(window.destroyed, isTrue);
  });

  test('unknown messages and messages after dispose are ignored', () async {
    await _fromRunner('somethingElse');
    channel.dispose();
    window.onClose();
    await shell.idle;
    await _fromRunner('activate');
    await shell.idle;
    expect(window.visible, isFalse);
  });

  test('a tray click brings a minimised window back instead of hiding it', () async {
    window.minimized = true;

    tray.clickIcon();
    await shell.idle;

    expect(window.visible, isTrue);
    expect(window.minimized, isFalse);
    expect(window.calls, contains('show'));
    expect(window.calls, isNot(contains('hide')));
  });
}
