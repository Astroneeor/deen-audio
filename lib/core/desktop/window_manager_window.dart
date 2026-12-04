import 'dart:ui';

import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

import 'desktop_window.dart';
import 'window_geometry.dart';

/// [DesktopWindow] backed by window_manager, with screens from
/// screen_retriever (the package window_manager itself uses for them).
class WindowManagerWindow with WindowListener implements DesktopWindow {
  WindowManagerWindow() {
    windowManager.addListener(this);
  }

  final _onClose = <void Function()>[];
  final _onGeometry = <void Function()>[];

  void _closed() {
    for (final f in List.of(_onClose)) {
      f();
    }
  }

  void _moved() {
    for (final f in List.of(_onGeometry)) {
      f();
    }
  }

  @override
  Future<List<ScreenArea>> screens() async {
    final primary = await screenRetriever.getPrimaryDisplay();
    final all = await screenRetriever.getAllDisplays();
    return [for (final d in all) _area(d, primary)];
  }

  static ScreenArea _area(Display d, Display primary) {
    final origin = d.visiblePosition ?? Offset.zero;
    final size = d.visibleSize ?? d.size;
    return ScreenArea(
      key: displayKey(d),
      visible: origin & size,
      primary:
          displayKey(d) == displayKey(primary) &&
          (d.visiblePosition ?? Offset.zero) ==
              (primary.visiblePosition ?? Offset.zero),
    );
  }

  /// screen_retriever leaves `id` empty on Linux and Windows, so screens are
  /// told apart by name and full size.
  static String displayKey(Display d) {
    if (d.id.isNotEmpty) return d.id;
    final w = d.size.width.round(), h = d.size.height.round();
    return '${d.name ?? 'display'}|${w}x$h';
  }

  @override
  Future<Rect> bounds() => windowManager.getBounds();
  @override
  Future<void> setBounds(Rect bounds) => windowManager.setBounds(bounds);
  @override
  Future<bool> isMaximized() => windowManager.isMaximized();
  @override
  Future<void> maximize() => windowManager.maximize();
  @override
  Future<void> setMinimumSize(Size size) => windowManager.setMinimumSize(size);
  @override
  Future<bool> isVisible() => windowManager.isVisible();
  @override
  Future<bool> isMinimized() => windowManager.isMinimized();

  @override
  Future<void> show() async {
    if (await windowManager.isMinimized()) await windowManager.restore();
    await windowManager.show();
    await windowManager.focus();
  }

  @override
  Future<void> hide() => windowManager.hide();
  @override
  Future<void> setPreventClose(bool prevent) =>
      windowManager.setPreventClose(prevent);
  @override
  Future<void> setBackgroundColor(Color color) =>
      windowManager.setBackgroundColor(color);
  @override
  Future<void> destroy() => windowManager.destroy();

  @override
  void addListener({void Function()? onClose, void Function()? onGeometry}) {
    if (onClose != null) _onClose.add(onClose);
    if (onGeometry != null) _onGeometry.add(onGeometry);
  }

  @override
  void onWindowClose() => _closed();
  @override
  void onWindowResized() => _moved();
  @override
  void onWindowMoved() => _moved();
  @override
  void onWindowMaximize() => _moved();
  @override
  void onWindowUnmaximize() => _moved();
  // Windows/macOS report the end of a drag only through resize/move; Linux
  // sends resize/move continuously, which the tracker debounces.
  @override
  void onWindowResize() => _moved();
  @override
  void onWindowMove() => _moved();
}
