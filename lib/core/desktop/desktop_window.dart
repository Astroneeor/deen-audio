import 'dart:ui';

import 'window_geometry.dart';

/// Smallest window the layout is designed for (sidebar rail + content).
const minimumWindowSize = Size(880, 560);

/// What the app needs from the native window. The real implementation
/// (window_manager + screen_retriever) is in window_manager_window.dart;
/// tests use a fake.
abstract class DesktopWindow {
  /// Screens connected now, with their usable areas.
  Future<List<ScreenArea>> screens();

  Future<Rect> bounds();
  Future<void> setBounds(Rect bounds);
  Future<bool> isMaximized();
  Future<void> maximize();
  Future<void> setMinimumSize(Size size);

  Future<bool> isVisible();

  /// Minimised to the taskbar. Windows still reports such a window as
  /// visible.
  Future<bool> isMinimized();

  /// Shows (restoring if minimised) and focuses the window.
  Future<void> show();
  Future<void> hide();

  /// While true, closing the window only calls [onClose] listeners.
  Future<void> setPreventClose(bool prevent);

  /// Colour shown behind Flutter's frame (before the first frame, while
  /// resizing).
  Future<void> setBackgroundColor(Color color);

  /// Closes the window for good, which ends the app.
  Future<void> destroy();

  /// [onClose]: the user asked to close the window (title bar, Alt+F4).
  /// [onGeometry]: moved, resized, maximised or restored.
  void addListener({void Function()? onClose, void Function()? onGeometry});
}
