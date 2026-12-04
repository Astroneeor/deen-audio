import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/theme/sakina_tokens.dart';
import '../../../../shared/layout/compact_layout.dart';
import '../../../../shared/widgets/compact/compact_top_bar.dart';
import '../../../../shared/widgets/route_mirror.dart';
import '../../../hadith/ui/hadith_search_section.dart';
import '../../../now_playing/providers/now_playing_providers.dart';
import '../../providers/quran_pane.dart';
import '../../providers/quran_search_providers.dart';
import 'quran_search_panel.dart';

/// Opens the Quran search over the whole window: a centred panel, or in the
/// compact (phone) layout a full-screen page with a back button. Choosing a
/// result closes it (and the now-playing view, if that covers the screen),
/// opens the reader and brings that ayah into view, highlighted.
Future<void> showQuranSearch(BuildContext context) {
  final router = GoRouter.of(context);
  Widget panel(BuildContext dialogContext, {bool fill = false}) => Consumer(
    builder: (_, ref, __) => QuranSearchPanel(
      fill: fill,
      onOpen: (hit) {
        Navigator.of(dialogContext).pop();
        ref.read(nowPlayingOpenProvider.notifier).state = false;
        ref
            .read(quranSearchActionsProvider)
            .openAyah(hit.surahNumber, hit.ayahNumber);
        ref.read(quranPaneProvider.notifier).showReader();
        goToTab(router, AppRoutes.quran);
      },
      onOpenHadith: (hadith) {
        Navigator.of(dialogContext).pop();
        ref.read(nowPlayingOpenProvider.notifier).state = false;
        openHadithFromSearch(ref, hadith);
        goToTab(router, AppRoutes.hadith);
      },
    ),
  );
  if (context.isCompact) {
    // Still a dialog route: Esc and the system back gesture close it.
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      transitionDuration: SakinaShape.fade,
      pageBuilder: (dialogContext, _, __) => _SearchPage(
        onBack: () => Navigator.of(dialogContext).pop(),
        child: panel(dialogContext, fill: true),
      ),
      transitionBuilder: (_, animation, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: SakinaShape.ease),
        child: child,
      ),
    );
  }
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
            child: panel(dialogContext),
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

/// The search as a page: a top bar with a back button over the panel, which
/// fills the rest (above the on-screen keyboard).
class _SearchPage extends StatelessWidget {
  const _SearchPage({required this.onBack, required this.child});

  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.sk.surface,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          children: [
            CompactTopBar(title: 'Search', onBack: onBack),
            Expanded(child: SafeArea(top: false, child: child)),
          ],
        ),
      ),
    );
  }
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

/// Sidebar entry that opens the search and shows its shortcut (where a
/// keyboard is expected).
class QuranSearchButton extends ConsumerWidget {
  const QuranSearchButton({super.key, this.dense = false});

  /// Less padding, for a short window.
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final mac = Theme.of(context).platform == TargetPlatform.macOS;
    final keyboard = ref.watch(
      platformCapabilitiesProvider.select((c) => c.hasKeyboardShortcuts),
    );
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
            if (keyboard)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  border: Border.all(color: sk.rule),
                  borderRadius: SakinaShape.radius,
                ),
                child: Text(
                  mac ? 'Cmd K' : 'Ctrl K',
                  style: TextStyle(fontSize: 11, color: sk.textMuted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
