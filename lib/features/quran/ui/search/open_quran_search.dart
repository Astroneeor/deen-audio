import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../core/theme/sakina_tokens.dart';
import '../../../hadith/ui/hadith_search_section.dart';
import '../../../now_playing/providers/now_playing_providers.dart';
import '../../providers/quran_search_providers.dart';
import 'quran_search_panel.dart';

/// Opens the Quran search over the whole window. Choosing a result closes
/// it (and the now-playing view, if that covers the screen), opens the
/// reader and brings that ayah into view, highlighted.
Future<void> showQuranSearch(BuildContext context) {
  final router = GoRouter.of(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close search',
    barrierColor: Colors.black.withValues(alpha: 0.35),
    transitionDuration: SakinaShape.fade,
    pageBuilder: (dialogContext, _, __) => SafeArea(
      child: Align(
        // Top-anchored, so the field stays put as the results grow.
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SakinaShape.space5,
            MediaQuery.sizeOf(dialogContext).height * 0.1,
            SakinaShape.space5,
            SakinaShape.space5,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 680,
              maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.72,
            ),
            child: Consumer(
              builder: (_, ref, __) => QuranSearchPanel(
                onOpen: (hit) {
                  Navigator.of(dialogContext).pop();
                  ref.read(nowPlayingOpenProvider.notifier).state = false;
                  ref
                      .read(quranSearchActionsProvider)
                      .openAyah(hit.surahNumber, hit.ayahNumber);
                  router.go(AppRoutes.quran);
                },
                onOpenHadith: (hadith) {
                  Navigator.of(dialogContext).pop();
                  ref.read(nowPlayingOpenProvider.notifier).state = false;
                  openHadithFromSearch(ref, hadith);
                  router.go(AppRoutes.hadith);
                },
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (_, animation, __, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: SakinaShape.ease,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, -0.02),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Opens the Quran search on Ctrl+F or Ctrl+K (⌘ on macOS) from anywhere in
/// [child], whether or not something has keyboard focus. Ignored while a
/// dialog, sheet or menu (including the search itself) is open.
class QuranSearchShortcuts extends StatefulWidget {
  const QuranSearchShortcuts({super.key, required this.child});

  final Widget child;

  @override
  State<QuranSearchShortcuts> createState() => _QuranSearchShortcutsState();
}

class _QuranSearchShortcutsState extends State<QuranSearchShortcuts> {
  static final _keys = {LogicalKeyboardKey.keyF, LogicalKeyboardKey.keyK};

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
    if (event is! KeyDownEvent || !_keys.contains(event.logicalKey)) {
      return false;
    }
    final kb = HardwareKeyboard.instance;
    if (!(kb.isControlPressed || kb.isMetaPressed) ||
        kb.isAltPressed ||
        kb.isShiftPressed) {
      return false;
    }
    if (!mounted || _popupOpen()) return false;
    showQuranSearch(context);
    return true;
  }

  /// True when the route holding keyboard focus is a dialog, sheet or menu.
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

/// Sidebar entry that opens the search and shows its shortcut.
class QuranSearchButton extends StatelessWidget {
  const QuranSearchButton({super.key, this.dense = false});

  /// Less padding, for a short window.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final mac = Theme.of(context).platform == TargetPlatform.macOS;
    return InkWell(
      onTap: () => showQuranSearch(context),
      borderRadius: SakinaShape.radius,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        padding: EdgeInsets.fromLTRB(16, dense ? 5 : 10, 12, dense ? 5 : 10),
        child: Row(
          children: [
            Icon(Icons.search, size: 18, color: sk.textMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Search',
                style: TextStyle(color: sk.textMuted, fontSize: 14),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                border: Border.all(color: sk.rule),
                borderRadius: SakinaShape.radius,
              ),
              child: Text(
                mac ? '⌘K' : 'Ctrl K',
                style: TextStyle(fontSize: 11, color: sk.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
