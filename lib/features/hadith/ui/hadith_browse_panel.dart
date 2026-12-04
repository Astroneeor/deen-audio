import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../providers/hadith_providers.dart';

/// Left panel: the downloaded collections, then a collection's categories
/// (or book sections), one level at a time with a way back.
class HadithBrowsePanel extends ConsumerWidget {
  const HadithBrowsePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(hadithBrowserProvider);
    final browser = ref.read(hadithBrowserProvider.notifier);
    final collections = ref.watch(hadithCollectionsProvider).valueOrNull;
    final collectionId = place.collectionId;

    if (collectionId == null) {
      if (collections == null) return const _PanelSkeleton();
      return ListView(
        padding: const EdgeInsets.symmetric(vertical: SakinaShape.space2),
        children: [
          const HadithPanelLabel('Collections'),
          for (final c in collections)
            HadithPanelRow(
              title: c.title,
              subtitle: c.titleArabic,
              trailing: '${c.hadithCount}',
              onTap: () => browser.openCollection(c.id),
            ),
        ],
      );
    }

    final collection = collections
        ?.where((c) => c.id == collectionId)
        .firstOrNull;
    final here = place.path.lastOrNull;
    final categories = ref.watch(hadithCategoriesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BackRow(
          label: here?.title ?? collection?.title ?? '',
          onBack: browser.back,
        ),
        Divider(height: 1, color: context.sk.rule),
        Expanded(
          child: categories.when(
            data: (list) => list.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(SakinaShape.space4),
                    child: Text(
                      here == null
                          ? 'This collection has no categories; its hadith '
                                'are listed on the right.'
                          : 'No subcategories. The hadith of '
                                '"${here.title}" are listed on the right.',
                      style: TextStyle(
                        fontSize: SakinaType.xs,
                        color: context.sk.textMuted,
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(
                      vertical: SakinaShape.space2,
                    ),
                    children: [
                      for (final c in list)
                        HadithPanelRow(
                          title: c.title,
                          trailing: c.hadithCount > 0
                              ? '${c.hadithCount}'
                              : null,
                          chevron: c.hasChildren,
                          onTap: () => browser.openCategory(c),
                        ),
                    ],
                  ),
            loading: () => const _PanelSkeleton(),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(SakinaShape.space4),
              child: Text(
                'Could not load categories: $e',
                style: TextStyle(color: context.sk.alertText),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class HadithPanelLabel extends StatelessWidget {
  const HadithPanelLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: SakinaType.xs,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: context.sk.brassText,
      ),
    ),
  );
}

class _BackRow extends StatelessWidget {
  const _BackRow({required this.label, required this.onBack});

  final String label;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onBack,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
      child: Row(
        children: [
          Icon(Icons.arrow_back, size: 16, color: context.sk.textMuted),
          const SizedBox(width: SakinaShape.space2),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: SakinaType.sm,
                fontWeight: FontWeight.w600,
                color: context.sk.text,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A collection or category row (finger-sized in the phone layout).
class HadithPanelRow extends StatelessWidget {
  const HadithPanelRow({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.chevron = false,
  });

  final String title;
  final String? subtitle;
  final String? trailing;
  final bool chevron;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return InkWell(
      onTap: onTap,
      borderRadius: SakinaShape.radius,
      child: Container(
        constraints: BoxConstraints(
          minHeight: context.isCompact ? compactTapTarget : 0,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: SakinaType.sm, color: sk.text),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      textDirection: TextDirection.rtl,
                      style: context.arabicText(
                        SakinaType.sm,
                        color: sk.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: TextStyle(fontSize: SakinaType.xs, color: sk.textMuted),
              ),
            if (chevron)
              Icon(Icons.chevron_right, size: 16, color: sk.textMuted),
          ],
        ),
      ),
    );
  }
}

class _PanelSkeleton extends StatelessWidget {
  const _PanelSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.all(20),
    children: [
      for (var i = 0; i < 5; i++) ...[
        const ShimmerBox(width: double.infinity, height: 14),
        const SizedBox(height: 18),
      ],
    ],
  );
}
