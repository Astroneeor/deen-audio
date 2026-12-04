import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../downloads/data/download_models.dart';
import '../../downloads/providers/download_actions.dart';
import '../../downloads/providers/download_providers.dart';
import '../data/alert_sounds.dart';
import '../providers/athan_providers.dart';
import '../providers/athan_settings_providers.dart';

/// Settings tile: which athan recording plays — the optional CC0 download,
/// or a file the user picks — with a preview.
class AthanSoundTile extends ConsumerWidget {
  const AthanSoundTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final caps = ref.watch(platformCapabilitiesProvider);
    final source = ref.watch(athanSourceProvider).valueOrNull;
    final custom = ref.watch(customAthanFileProvider);
    final items = ref.watch(packItemsProvider(athanPackId));
    final item = items.isEmpty ? null : items.first;
    final playing = ref.watch(athanPlayingProvider).valueOrNull ?? false;
    final busy =
        item != null &&
        (item.status == DownloadStatus.queued ||
            item.status == DownloadStatus.running);

    final String detail = switch (source) {
      AthanSource.custom => 'Your file: ${p.basename(custom ?? '')}',
      AthanSource.downloaded =>
        '"Beautiful adhan" by Adam-synagda · CC0 · Wikimedia Commons',
      _ when busy => 'Downloading the athan…',
      _ when item?.status == DownloadStatus.failed =>
        'Download failed: ${item?.error ?? 'unknown error'}',
      _ when !caps.canDownloadFiles => 'The chime plays at prayer times.',
      _ => 'Not downloaded yet — until then the chime plays instead.',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.campaign_outlined, color: sk.textMuted, size: 18),
              const SizedBox(width: 12),
              Text(
                'Athan sound',
                style: TextStyle(color: sk.text, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 30),
            child: Text(
              detail,
              style: TextStyle(
                color:
                    item?.status == DownloadStatus.failed &&
                        source == AthanSource.none
                    ? sk.alertText
                    : sk.textMuted,
                fontSize: 12,
              ),
            ),
          ),
          if (busy) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 30),
              child: LinearProgressIndicator(
                value: item.progress,
                minHeight: 3,
                color: sk.accentText,
                backgroundColor: sk.rule,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 22),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (source == AthanSource.none &&
                    !busy &&
                    caps.canDownloadFiles)
                  _action(
                    context,
                    Icons.download_outlined,
                    'Download athan (CC0, 1.8 MB)',
                    () => ref
                        .read(downloadActionsProvider)
                        .downloadFile(athanFileId),
                  ),
                if (source != null && source != AthanSource.none)
                  _action(
                    context,
                    playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                    playing ? 'Stop' : 'Preview',
                    playing
                        ? () => ref.read(athanControllerProvider).stop()
                        : () => ref.read(athanControllerProvider).preview(),
                  ),
                if (caps.canPickFiles)
                  _action(
                    context,
                    Icons.folder_open_outlined,
                    'Choose a file…',
                    () async {
                      final path = await ref.read(athanFilePickerProvider)();
                      if (path != null) {
                        await ref
                            .read(customAthanFileProvider.notifier)
                            .set(path);
                      }
                    },
                  ),
                if (custom != null)
                  _action(
                    context,
                    Icons.close,
                    'Forget my file',
                    () => ref.read(customAthanFileProvider.notifier).set(null),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _action(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onPressed,
  ) => TextButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 18),
    label: Text(label),
    style: TextButton.styleFrom(
      foregroundColor: context.sk.accentText,
      shape: const RoundedRectangleBorder(borderRadius: SakinaShape.radius),
    ),
  );
}
