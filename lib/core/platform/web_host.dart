import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the browser page tells the running app: the safe-area insets (notch,
/// home indicator) and whether a newer version has been downloaded and is
/// waiting; and the one thing the app asks of the browser, going back in
/// its history. On desktop this is [WebHost.none] and never changes.
class WebHost {
  WebHost({
    ValueListenable<EdgeInsets>? safeArea,
    ValueListenable<bool>? updateReady,
    VoidCallback? applyUpdate,
    this.historyBack,
  }) : safeArea = safeArea ?? ValueNotifier(EdgeInsets.zero),
       updateReady = updateReady ?? ValueNotifier(false),
       applyUpdate = applyUpdate ?? _nothing;

  /// Not in a browser.
  static final none = WebHost();

  /// Parts of the screen covered by the device (logical pixels). Flutter's
  /// web engine reports none of this itself.
  final ValueListenable<EdgeInsets> safeArea;

  /// A new version is ready; [applyUpdate] switches to it.
  final ValueListenable<bool> updateReady;

  /// Activates the waiting version and reloads the page.
  final VoidCallback applyUpdate;

  /// Goes back [steps] entries in the browser's history, as its back button
  /// does (the URL arrives a moment later). Null where there is no browser
  /// history.
  final void Function(int steps)? historyBack;

  static void _nothing() {}
}

/// Provides the [WebHost]; overridden in main.dart with the platform's.
final webHostProvider = Provider<WebHost>((ref) => WebHost.none);
