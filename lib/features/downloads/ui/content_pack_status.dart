import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../data/catalog.dart';
import '../data/content_pack_installer.dart';
import '../providers/content_providers.dart';
import '../providers/download_providers.dart';

/// Under an imported pack's card: the version on offer, then the import's
/// state (importing, installed with its version, or failed with a retry).
class ContentPackStatus extends ConsumerWidget {
  const ContentPackStatus({super.key, required this.pack});

  final CatalogPack pack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final installed = ref.watch(installedPackProvider(pack.id));
    final progress = ref.watch(packInstallProgressProvider(pack.id));
    final downloaded = ref.watch(packProgressProvider(pack.id));
    final fileDone =
        downloaded.total > 0 && downloaded.done == downloaded.total;

    final (String text, Color color, bool retry) = switch (progress) {
      InstallProgress(busy: true, :final phase, :final fraction) => (
        switch (phase) {
          InstallPhase.categories =>
            'Fetching categories${fraction == null ? '' : ' ${(fraction * 100).round()}%'}',
          InstallPhase.writing => 'Saving for offline reading…',
          _ => 'Importing…',
        },
        sk.textMuted,
        false,
      ),
      InstallProgress(phase: InstallPhase.failed, :final error) => (
        'Import failed: ${error ?? 'unknown error'}',
        sk.alertText,
        true,
      ),
      _ when installed != null => (
        'Installed · ${installed.credit}',
        sk.accentText,
        false,
      ),
      _ when fileDone => ('Downloaded, not imported yet', sk.textMuted, true),
      _ => (
        'Version ${pack.version} · ${pack.attribution ?? pack.sourceName}',
        sk.textMuted,
        false,
      ),
    };
    return Padding(
      padding: const EdgeInsets.only(top: SakinaShape.space1),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: SakinaType.xs, color: color),
            ),
          ),
          if (retry)
            TextButton(
              onPressed: () =>
                  ref.read(contentPackActionsProvider).reinstall(pack),
              child: const Text('Import'),
            ),
        ],
      ),
    );
  }
}
