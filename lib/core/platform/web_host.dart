import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the browser page tells the running app: the safe-area insets (notch,
/// home indicator) and whether a newer version has been downloaded and is
/// waiting. On desktop this is [WebHost.none] and never changes.
class WebHost {
  WebHost({
    ValueListenable<EdgeInsets>? safeArea,
    ValueListenable<bool>? updateReady,
    VoidCallback? applyUpdate,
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

  static void _nothing() {}
}

/// Provides the [WebHost]; overridden in main.dart with the platform's.
final webHostProvider = Provider<WebHost>((ref) => WebHost.none);
