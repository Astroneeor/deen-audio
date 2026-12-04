import 'dart:ui';

import 'package:deen_audio/core/desktop/desktop_window.dart';
import 'package:deen_audio/core/desktop/tray_port.dart';
import 'package:deen_audio/core/desktop/window_geometry.dart';

/// In-memory [DesktopWindow] that records what the app asked of it.
class FakeDesktopWindow implements DesktopWindow {
  FakeDesktopWindow({
    this.screenList = const [],
    this.currentBounds = const Rect.fromLTWH(0, 0, 1280, 800),
  });

  List<ScreenArea> screenList;
  Rect currentBounds;
  bool maximized = false;
  bool visible = true;
  bool minimized = false;
  bool preventClose = false;
  bool destroyed = false;
  Size? minimumSize;
  Color? background;
  final calls = <String>[];

  final _closeListeners = <void Function()>[];
  final _geometryListeners = <void Function()>[];

  /// Simulates the user closing the window from the title bar.
  void onClose() {
    for (final f in List.of(_closeListeners)) {
      f();
    }
  }

  /// Simulates a move / resize.
  void onGeometry() {
    for (final f in List.of(_geometryListeners)) {
      f();
    }
  }

  @override
  Future<List<ScreenArea>> screens() async => screenList;
  @override
  Future<Rect> bounds() async => currentBounds;
  @override
  Future<void> setBounds(Rect bounds) async {
    calls.add('setBounds');
    currentBounds = bounds;
  }

  @override
  Future<bool> isMaximized() async => maximized;
  @override
  Future<void> maximize() async {
    calls.add('maximize');
    maximized = true;
  }

  @override
  Future<void> setMinimumSize(Size size) async => minimumSize = size;
  @override
  Future<bool> isVisible() async => visible;
  @override
  Future<bool> isMinimized() async => minimized;
  @override
  Future<void> show() async {
    calls.add('show');
    visible = true;
    minimized = false;
  }

  @override
  Future<void> hide() async {
    calls.add('hide');
    visible = false;
  }

  @override
  Future<void> setPreventClose(bool prevent) async => preventClose = prevent;
  @override
  Future<void> setBackgroundColor(Color color) async => background = color;
  @override
  Future<void> destroy() async {
    calls.add('destroy');
    destroyed = true;
  }

  @override
  void addListener({void Function()? onClose, void Function()? onGeometry}) {
    if (onClose != null) _closeListeners.add(onClose);
    if (onGeometry != null) _geometryListeners.add(onGeometry);
  }
}

/// [TrayPort] that records menus and lets tests click items.
class FakeTrayPort implements TrayPort {
  FakeTrayPort({this.available = true});

  bool available;
  List<TrayEntry>? menu;
  bool disposed = false;
  void Function(String key)? _onAction;
  void Function()? _onIconClick;

  @override
  Future<bool> init({
    required void Function(String key) onAction,
    required void Function() onIconClick,
  }) async {
    _onAction = onAction;
    _onIconClick = onIconClick;
    return available;
  }

  @override
  Future<void> setMenu(List<TrayEntry> entries) async => menu = entries;

  @override
  Future<void> dispose() async => disposed = true;

  void click(String key) => _onAction?.call(key);
  void clickIcon() => _onIconClick?.call();

  TrayEntry entry(String key) => menu!.firstWhere((e) => e.key == key);
}
