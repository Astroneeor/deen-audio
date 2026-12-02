import 'package:deen_audio/core/desktop/desktop_shell.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_desktop_window.dart';

class _Player implements ShellPlayer {
  final calls = <String>[];
  @override
  void playPause() => calls.add('playPause');
  @override
  void next() => calls.add('next');
  @override
  void previous() => calls.add('previous');
}

void main() {
  late FakeDesktopWindow window;
  late FakeTrayPort tray;
  late _Player player;
  late DesktopShell shell;

  setUp(() {
    window = FakeDesktopWindow();
    tray = FakeTrayPort();
    player = _Player();
    shell = DesktopShell(window: window, tray: tray, player: player);
  });

  test('builds the tray menu from the playback state', () async {
    await shell.start(keepInTray: true);
    expect(shell.trayAvailable, isTrue);
    expect(tray.menu!.map((e) => e.key), [
      'toggleWindow',
      '',
      'nowPlaying',
      'playPause',
      'next',
      'previous',
      '',
      'quit',
    ]);
    expect(tray.entry('toggleWindow').label, 'Hide Deen Audio');
    expect(tray.entry('nowPlaying').enabled, isFalse);
    expect(tray.entry('nowPlaying').label, 'Nothing playing');
    expect(tray.entry('playPause').enabled, isFalse);

    await shell.updatePlayback(playing: true, title: 'Al-Faatiha');
    expect(tray.entry('nowPlaying').label, 'Al-Faatiha');
    expect(tray.entry('nowPlaying').enabled, isFalse);
    expect(tray.entry('playPause').label, 'Pause');
    expect(tray.entry('playPause').enabled, isTrue);

    await shell.updatePlayback(playing: false, title: 'Al-Faatiha');
    expect(tray.entry('playPause').label, 'Play');

    await shell.updatePlayback(playing: false, title: 'x' * 80);
    expect(tray.entry('nowPlaying').label.length, lessThanOrEqualTo(48));
    expect(tray.entry('nowPlaying').label, endsWith('…'));
  });

  test('tray items drive playback', () async {
    await shell.start(keepInTray: true);
    tray
      ..click('playPause')
      ..click('next')
      ..click('previous');
    await shell.idle;
    expect(player.calls, ['playPause', 'next', 'previous']);
  });

  test('closing hides to the tray when "keep running" is on', () async {
    await shell.start(keepInTray: true);
    expect(window.preventClose, isTrue);

    window.onClose();
    await shell.idle;
    expect(window.visible, isFalse);
    expect(window.destroyed, isFalse);
    expect(tray.entry('toggleWindow').label, 'Show Deen Audio');

    tray.click('toggleWindow');
    await shell.idle;
    expect(window.visible, isTrue);
    expect(tray.entry('toggleWindow').label, 'Hide Deen Audio');
  });

  test('closing quits when "keep running" is off', () async {
    await shell.start(keepInTray: false);
    window.onClose();
    await shell.idle;
    expect(window.destroyed, isTrue);
    expect(tray.disposed, isTrue);
  });

  test('switching the setting takes effect at the next close', () async {
    await shell.start(keepInTray: false);
    await shell.setKeepInTray(true);
    window.onClose();
    await shell.idle;
    expect(window.visible, isFalse);
    expect(window.destroyed, isFalse);
  });

  test('without a tray, closing quits even with "keep running" on', () async {
    tray.available = false;
    await shell.start(keepInTray: true);
    expect(shell.trayAvailable, isFalse);
    expect(tray.menu, isNull);
    window.onClose();
    await shell.idle;
    expect(window.destroyed, isTrue);
  });

  test('Quit in the tray really quits, even when hidden', () async {
    await shell.start(keepInTray: true);
    window.onClose();
    await shell.idle;
    tray.click('quit');
    await shell.idle;
    expect(window.destroyed, isTrue);
    expect(tray.disposed, isTrue);
  });

  test('clicking the tray icon toggles the window', () async {
    await shell.start(keepInTray: true);
    tray.clickIcon();
    await shell.idle;
    expect(window.visible, isFalse);
    tray.clickIcon();
    await shell.idle;
    expect(window.visible, isTrue);
  });
}
