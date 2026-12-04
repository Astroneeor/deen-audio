import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../nav_items.dart';
import '../shell_layers.dart';

/// The compact layout's "More" page: the places that are not in the bottom
/// navigation (see [NavItem.morePage]), one row each.
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: SakinaShape.space2),
      children: [for (final item in NavItem.morePage) _MoreRow(item: item)],
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({required this.item});

  final NavItem item;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return InkWell(
      onTap: () => showScreen(context, item.route),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: SakinaShape.space5),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: sk.ruleSoft)),
        ),
        child: Row(
          children: [
            Icon(item.icon, size: 22, color: sk.brassText),
            const SizedBox(width: SakinaShape.space4),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: SakinaShape.space2,
                ),
                child: Text(
                  item.label,
                  style: TextStyle(fontSize: SakinaType.md, color: sk.text),
                ),
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: sk.textMuted),
          ],
        ),
      ),
    );
  }
}
