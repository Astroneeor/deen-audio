import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/quran_foundation/qf_models.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../../quran/providers/qf_providers.dart';
import '../providers/content_providers.dart';

/// One downloadable Quran.com resource: name, author and language, and a
/// Download / Remove action with its in-flight state.
class QfResourceRow extends ConsumerWidget {
  const QfResourceRow({super.key, required this.resource});

  final QfResource resource;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final installed = ref.watch(installedPackProvider(resource.packId)) != null;
    final busy = ref.watch(
      qfActionsProvider.select((s) => s.busy.contains(resource.packId)),
    );
    final details = [?resource.authorName, ?resource.languageName].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SakinaShape.space1),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resource.name,
                  style: TextStyle(fontSize: SakinaType.sm, color: sk.text),
                ),
                if (details.isNotEmpty)
                  Text(
                    details,
                    style: TextStyle(
                      fontSize: SakinaType.xs,
                      color: sk.textMuted,
                    ),
                  ),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.only(top: SakinaShape.space1),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
              ],
            ),
          ),
          const SizedBox(width: SakinaShape.space3),
          if (installed)
            TextButton(
              onPressed: busy
                  ? null
                  : () => ref
                        .read(qfActionsProvider.notifier)
                        .remove(resource.packId),
              child: const Text('Remove'),
            )
          else
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () =>
                        ref.read(qfActionsProvider.notifier).install(resource),
              child: Text(busy ? 'Downloading…' : 'Download'),
            ),
        ],
      ),
    );
  }
}

/// A heading and the downloadable resources of [group] (fetched when shown).
class QfGroupSection extends ConsumerWidget {
  const QfGroupSection({super.key, required this.group, required this.title});

  final QfGroup group;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final list = ref.watch(qfResourcesProvider(group));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: SakinaShape.space5, bottom: 4),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: SakinaType.xs,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: sk.brassText,
            ),
          ),
        ),
        ...switch (list) {
          AsyncData(:final value) when value.isEmpty => [
            Text('None offered.', style: TextStyle(color: sk.textMuted)),
          ],
          AsyncData(:final value) => [
            for (final r in value) QfResourceRow(resource: r),
          ],
          AsyncError(:final error) => [
            Text(
              "Couldn't load the list: $error",
              style: TextStyle(color: sk.alertText, fontSize: SakinaType.xs),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => ref.invalidate(qfResourcesProvider(group)),
                child: const Text('Try again'),
              ),
            ),
          ],
          _ => [
            for (var i = 0; i < 3; i++)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: ShimmerBox(width: double.infinity, height: 28),
              ),
          ],
        },
      ],
    );
  }
}
