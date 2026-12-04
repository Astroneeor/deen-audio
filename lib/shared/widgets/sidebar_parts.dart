import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/desktop/desktop_providers.dart';
import '../../core/theme/sakina_ornament.dart';
import '../../core/theme/sakina_tokens.dart';
import '../../features/quran/ui/search/open_quran_search.dart';
import 'shell_layers.dart';

/// Sidebar widths: full (icon + label) and collapsed icon rail.
const sidebarExpandedWidth = 220.0;
const sidebarRailWidth = 72.0;

/// Below this width the sidebar lays out as the icon rail (also while the
/// width animates, so labels never squeeze).
const sidebarRailBreakpoint = 180.0;

String get _ctrl =>
    defaultTargetPlatform == TargetPlatform.macOS ? 'Cmd+' : 'Ctrl+';

/// Button that collapses / expands the sidebar (same as Ctrl+B).
class SidebarToggleButton extends ConsumerWidget {
  const SidebarToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collapsed = ref.watch(sidebarCollapsedProvider);
    final label = collapsed ? 'Expand sidebar' : 'Collapse sidebar';
    return IconButton(
      tooltip: '$label (${_ctrl}B)',
      onPressed: ref.read(sidebarCollapsedProvider.notifier).toggle,
      iconSize: 18,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
      padding: EdgeInsets.zero,
      color: context.sk.textMuted,
      hoverColor: context.sk.raised,
      focusColor: context.sk.raised,
      style: IconButton.styleFrom(
        shape: const RoundedRectangleBorder(borderRadius: SakinaShape.radius),
      ),
      icon: Icon(
        collapsed
            ? Icons.keyboard_double_arrow_right
            : Icons.keyboard_double_arrow_left,
        semanticLabel: label,
      ),
    );
  }
}

/// App mark + name, with the collapse button; just the mark in the rail.
class SidebarHeader extends StatelessWidget {
  const SidebarHeader({super.key, required this.rail});

  final bool rail;

  @override
  Widget build(BuildContext context) {
    if (rail) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(0, 24, 0, 16),
        child: Center(child: SakinaStar(size: 26)),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 8, 12),
      child: Row(
        children: [
          const SakinaStar(size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Deen Audio',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.display(
                SakinaType.lg - 2,
                weight: FontWeight.w700,
              ),
            ),
          ),
          const SidebarToggleButton(),
        ],
      ),
    );
  }
}

/// Icon-only Quran search entry for the rail.
class RailSearchButton extends StatelessWidget {
  const RailSearchButton({super.key});

  @override
  Widget build(BuildContext context) {
    return RailIconButton(
      tooltip: 'Search (${_ctrl}K)',
      icon: Icons.search,
      color: context.sk.textMuted,
      onTap: () => showQuranSearch(context),
    );
  }
}

/// A square rail button with a tooltip, hover and focus states, and the
/// 4 px brass edge when [active].
class RailIconButton extends StatelessWidget {
  const RailIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
    required this.color,
    this.active = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Tooltip(
      message: tooltip,
      preferBelow: false,
      waitDuration: const Duration(milliseconds: 400),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: InkWell(
          onTap: onTap,
          borderRadius: SakinaShape.radius,
          hoverColor: sk.raised,
          focusColor: sk.raised,
          child: AnimatedContainer(
            duration: SakinaShape.fade,
            curve: SakinaShape.ease,
            height: 44,
            decoration: BoxDecoration(
              color: active ? sk.raised : Colors.transparent,
              borderRadius: SakinaShape.radius,
              border: Border(
                left: BorderSide(
                  color: active ? sk.brass : Colors.transparent,
                  width: 4,
                ),
              ),
            ),
            child: Center(child: Icon(icon, size: 20, color: color)),
          ),
        ),
      ),
    );
  }
}

/// Settings entry at the foot of the sidebar (icon only in the rail).
class SidebarSettingsButton extends StatelessWidget {
  const SidebarSettingsButton({super.key, required this.rail});

  final bool rail;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final isActive = location.startsWith(AppRoutes.settings);
    final color = isActive ? context.sk.brassText : context.sk.textMuted;
    void open() => showScreen(context, AppRoutes.settings);
    if (rail) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: RailIconButton(
          tooltip: 'Settings',
          icon: Icons.settings_outlined,
          color: color,
          active: isActive,
          onTap: open,
        ),
      );
    }
    return InkWell(
      onTap: open,
      child: AnimatedContainer(
        duration: SakinaShape.fade,
        curve: SakinaShape.ease,
        decoration: BoxDecoration(
          color: isActive ? context.sk.raised : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: isActive ? context.sk.brass : Colors.transparent,
              width: 4,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.settings_outlined, size: 18, color: color),
              const SizedBox(width: 12),
              Text(
                'Settings',
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
