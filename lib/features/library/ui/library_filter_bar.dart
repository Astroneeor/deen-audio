import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/track.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../providers/library_providers.dart';

/// Horizontal scrollable row of filter chips: All | Quran | Adhkar | Nasheeds | White Noise.
class LibraryFilterBar extends ConsumerWidget {
  const LibraryFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(trackTypeFilterProvider);
    final favourites = ref.watch(favouritesOnlyProvider);
    void pick(TrackType? type, {bool favs = false}) {
      ref.read(trackTypeFilterProvider.notifier).state = type;
      ref.read(favouritesOnlyProvider.notifier).state = favs;
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(
        horizontal: context.isCompact ? 12 : 20,
        vertical: context.isCompact ? 6 : 10,
      ),
      child: Row(
        children: [
          _FilterChip(
            label: 'All',
            selected: current == null && !favourites,
            onTap: () => pick(null),
          ),
          _FilterChip(
            label: 'Favourites',
            icon: Icons.favorite,
            selected: favourites,
            onTap: () => pick(null, favs: !favourites),
          ),
          ...TrackType.values.map(
            (type) => _FilterChip(
              label: type.label,
              selected: current == type && !favourites,
              onTap: () => pick(type),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.sk.accentText : context.sk.textMuted;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: SakinaShape.radius,
          child: AnimatedContainer(
            duration: SakinaShape.fade,
            curve: SakinaShape.ease,
            // Finger-sized on a phone.
            padding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: context.isCompact ? 12 : 6,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? context.sk.accentText.withValues(alpha: 0.15)
                  : context.sk.raised,
              borderRadius: SakinaShape.radius,
              border: Border.all(
                color: selected ? context.sk.accentText : Colors.transparent,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 13, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                    color: fg,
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
