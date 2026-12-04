import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/desktop/desktop_providers.dart';
import '../../core/theme/sakina_tokens.dart';

/// Sits above the router (MaterialApp.builder): starts the desktop shell
/// (tray + close-to-tray) and keeps the native window's background colour
/// on the active theme's page colour, so resizing never flashes black or
/// white at the edges.
class DesktopShellHost extends ConsumerStatefulWidget {
  const DesktopShellHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DesktopShellHost> createState() => _DesktopShellHostState();
}

class _DesktopShellHostState extends ConsumerState<DesktopShellHost> {
  Color? _background;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bg = context.sk.bg;
    if (bg == _background) return;
    _background = bg;
    // On Windows window_manager's background call changes the window's
    // composition (accent) mode, so it is left to the runner there.
    // (defaultTargetPlatform rather than dart:io's Platform, which throws in
    // a browser; there is no native window there at all.)
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.windows) return;
    ref
        .read(desktopStartupProvider)
        .window
        ?.setBackgroundColor(bg)
        .catchError((Object e) => debugPrint('Window background: $e'));
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(desktopShellProvider);
    return widget.child;
  }
}
