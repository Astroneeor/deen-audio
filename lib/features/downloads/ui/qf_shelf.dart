import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/quran_foundation/qf_models.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../quran/data/qf/qf_content_sync.dart';
import '../../quran/providers/qf_providers.dart';
import 'qf_resource_row.dart';

/// The Downloads "Quran.com" tab: what is kept (with the weekly-sync
/// notice and Sync now), then, once the user asks, the translations,
/// tafsir and word-by-word sets Quran Foundation offers.
class QfShelf extends ConsumerWidget {
  const QfShelf({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final small = TextStyle(fontSize: SakinaType.xs, color: sk.textMuted);
    if (!ref.watch(qfAvailableProvider)) {
      final web = ref.watch(platformCapabilitiesProvider).isWeb;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(SakinaShape.space6),
          child: Text(
            web
                ? 'Quran.com translations and tafsir are not available in '
                      'the web app yet.'
                : 'Quran.com downloads need Quran Foundation API access, which '
                      'this build was made without.\nFor development, run with '
                      '--dart-define=QF_CLIENT_ID=… and QF_CLIENT_SECRET=… '
                      '(or QF_PROXY_URL=…).',
            textAlign: TextAlign.center,
            style: TextStyle(color: sk.textMuted),
          ),
        ),
      );
    }
    final kept = [
      for (final k in const ['quranTranslation', 'tafsir', 'wordByWord'])
        ...ref.watch(qfInstalledProvider(k)),
    ];
    final actions = ref.watch(qfActionsProvider);
    final syncing = actions.busy.contains('sync');
    final checked = [
      for (final p in kept)
        if (p.checkedAt != null) p.checkedAt!,
    ]..sort();
    final browsing = ref.watch(qfBrowseProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Text(
          'Translations, tafsir and word-by-word from Quran.com are kept on '
          'this device for offline reading. While they are kept, the app '
          'refreshes them from Quran Foundation at least once a week when '
          'online, as their terms require. Remove one to stop.',
          style: TextStyle(
            fontSize: SakinaType.sm,
            color: sk.text,
            height: 1.5,
          ),
        ),
        const SizedBox(height: SakinaShape.space3),
        Row(
          children: [
            Expanded(
              child: Text(
                kept.isEmpty
                    ? 'Nothing downloaded yet.'
                    : 'Last synced ${_date(checked.firstOrNull)}',
                style: small,
              ),
            ),
            if (kept.isNotEmpty)
              TextButton.icon(
                onPressed: syncing
                    ? null
                    : () => ref.read(qfActionsProvider.notifier).syncNow(),
                icon: const Icon(Icons.sync, size: 16),
                label: Text(syncing ? 'Syncing…' : 'Sync now'),
              ),
          ],
        ),
        if (actions.error case final error?)
          Text(
            error,
            style: TextStyle(color: sk.alertText, fontSize: SakinaType.xs),
          ),
        for (final p in kept)
          QfResourceRow(
            resource: QfResource(
              group: QfContentSync.parsePackId(p.id)!.$1,
              id: QfContentSync.parsePackId(p.id)!.$2,
              name: p.title,
              languageName: p.language,
            ),
          ),
        const SizedBox(height: SakinaShape.space4),
        if (!browsing)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => ref.read(qfBrowseProvider.notifier).state = true,
              icon: const Icon(Icons.travel_explore, size: 18),
              label: const Text('Browse Quran.com'),
            ),
          )
        else ...const [
          QfGroupSection(group: QfGroup.translations, title: 'Translations'),
          QfGroupSection(group: QfGroup.tafsirs, title: 'Tafsir'),
          QfGroupSection(group: QfGroup.wordByWord, title: 'Word by word'),
        ],
        const SizedBox(height: SakinaShape.space5),
        Text(
          '${QfContentSync.credit} (quran.foundation). Each translation and '
          'tafsir is credited to its named author or edition.',
          style: small,
        ),
      ],
    );
  }

  static String _date(DateTime? d) {
    if (d == null) return 'never';
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
  }
}
