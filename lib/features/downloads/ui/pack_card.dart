import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/utils/byte_formatter.dart';
import '../data/catalog.dart';
import '../providers/download_actions.dart';
import '../providers/download_providers.dart';
import '../providers/pack_view.dart';
import 'confirm_download.dart';
import 'content_pack_status.dart';
import 'pack_files_sheet.dart';
import 'pack_menu.dart';

/// What a pack's files are called: surahs for a reciter, files otherwise.
String packUnit(CatalogPack pack) =>
    pack.kind == PackKind.quranReciter ? 'surahs' : 'files';

/// One catalog pack: title, source, progress, how much is left to download
/// and the actions that fit its state (see [packViewOf]), plus file choice
/// and a menu. A large "Download all" asks first, naming the size.
class PackCard extends ConsumerWidget {
  final CatalogPack pack;

  const PackCard({super.key, required this.pack});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(packProgressProvider(pack.id));
    final view = ref.watch(packViewProvider(pack.id));
    final failure = view.failure;
    final started = ref.watch(packItemsProvider(pack.id)).isNotEmpty;
    final left = ref.watch(packRemainingBytesProvider(pack.id));

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      decoration: BoxDecoration(
        color: context.sk.surface,
        borderRadius: SakinaShape.radius,
        border: Border.all(color: context.sk.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _Titles(pack: pack)),
              PackMenu(pack: pack, hasDownloads: started),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (started) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress.total == 0
                        ? 0
                        : progress.done / progress.total,
                    minHeight: 4,
                    borderRadius: SakinaShape.radius,
                    color: context.sk.accentText,
                    backgroundColor: context.sk.raised,
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  '${progress.done} of ${progress.total} ${packUnit(pack)}'
                  '${left == null ? '' : ' · ${formatBytes(left)} to download'}',
                  style: TextStyle(color: context.sk.textMuted, fontSize: 12),
                ),
                if (pack.kind.isImported) ContentPackStatus(pack: pack),
                if (failure != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Failed: $failure',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.sk.alertText, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final (i, action) in view.actions.indexed)
                      _actionButton(context, ref, action, primary: i == 0),
                    TextButton(
                      onPressed: () => showPackFiles(context, pack),
                      child: Text('Choose ${packUnit(pack)}'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Starts the whole pack, after a confirmation when it is large.
  Future<void> _downloadAll(BuildContext context, WidgetRef ref) async {
    final actions = ref.read(downloadActionsProvider);
    final bytes = ref.read(packRemainingBytesProvider(pack.id));
    if (bytes != null && bytes >= confirmDownloadBytes) {
      final count =
          pack.files.length - ref.read(packItemsProvider(pack.id)).length;
      final ok = await confirmDownloadAll(
        context,
        title: pack.title,
        what: '$count ${packUnit(pack)}',
        size: formatBytes(bytes),
      );
      if (!ok) return;
    }
    await actions.downloadPack(pack.id);
  }

  /// The main action is filled; any further one (Download all) is a text
  /// button, like Choose surahs.
  Widget _actionButton(
    BuildContext context,
    WidgetRef ref,
    PackAction action, {
    required bool primary,
  }) {
    final actions = ref.read(downloadActionsProvider);
    final id = pack.id;
    final (label, onPressed) = switch (action) {
      PackAction.pause => ('Pause', () => actions.pausePack(id)),
      PackAction.retry => ('Retry', () => actions.resumePack(id)),
      PackAction.resume => ('Resume', () => actions.resumePack(id)),
      PackAction.downloadAll => (
        'Download all',
        () => _downloadAll(context, ref),
      ),
    };
    return primary
        ? ElevatedButton(onPressed: onPressed, child: Text(label))
        : TextButton(onPressed: onPressed, child: Text(label));
  }
}

class _Titles extends StatelessWidget {
  final CatalogPack pack;

  const _Titles({required this.pack});

  @override
  Widget build(BuildContext context) {
    final subtitle = [?pack.subtitle, pack.sourceName].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          pack.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: context.sk.text,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: context.sk.textMuted, fontSize: 12),
        ),
      ],
    );
  }
}
