import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/desktop/desktop_providers.dart';

/// Collapses / expands the sidebar on Ctrl+B (⌘B on macOS) from anywhere in
/// [child], whether or not something has keyboard focus. Ignored while a
/// dialog, sheet or menu is open.
class SidebarShortcuts extends ConsumerStatefulWidget {
  const SidebarShortcuts({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SidebarShortcuts> createState() => _SidebarShortcutsState();
}

class _SidebarShortcutsState extends ConsumerState<SidebarShortcuts> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.keyB) {
      return false;
    }
    final kb = HardwareKeyboard.instance;
    if (!(kb.isControlPressed || kb.isMetaPressed) ||
        kb.isAltPressed ||
        kb.isShiftPressed) {
      return false;
    }
    if (!mounted || _popupOpen()) return false;
    ref.read(sidebarCollapsedProvider.notifier).toggle();
    return true;
  }

  bool _popupOpen() {
    final focus = FocusManager.instance.primaryFocus?.context;
    if (focus != null && focus.mounted) {
      return ModalRoute.of(focus) is PopupRoute;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
