import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../nav_items.dart';
import '../sakina_label.dart';
import '../shell_layers.dart';

/// The compact layout's bottom navigation: Home, Quran, Adhkar, Prayer and
/// More (see [NavItem.bottomBar]), on the Sakina surface tone, padded above
/// the home indicator. The current place is brass with a brass edge, as in
/// the sidebar; More is current on its page and on every place it lists.
class CompactNavBar extends StatelessWidget {
  const CompactNavBar({super.key});

  /// Height of the row of destinations, without the home-indicator padding.
  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final location = GoRouterState.of(context).uri.path;
    final underMore = NavItem.morePage.any((i) => i.matches(location));
    return Material(
      color: sk.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: sk.rule)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in NavItem.bottomBar)
                  Expanded(
                    child: _Destination(
                      item: item,
                      active:
                          item.matches(location) ||
                          (underMore && item == NavItem.more),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({required this.item, required this.active});

  final NavItem item;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final color = active ? sk.brassText : sk.textMuted;
    void open() => showScreen(context, item.route);
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      onTap: open,
      excludeSemantics: true,
      child: InkWell(
        onTap: open,
        child: Column(
          children: [
            // The brass edge marks the current place, as in the sidebar.
            AnimatedContainer(
              duration: SakinaShape.fade,
              curve: SakinaShape.ease,
              height: SakinaShape.ruleStrong,
              width: 32,
              color: active ? sk.brass : Colors.transparent,
            ),
            const Spacer(),
            Icon(active ? item.activeIcon : item.icon, size: 22, color: color),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SakinaLabel(item.label, color: color),
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
