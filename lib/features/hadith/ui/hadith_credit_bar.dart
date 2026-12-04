import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/content_pack.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../downloads/data/content_pack_installer.dart';
import '../../downloads/data/content_updates.dart';
import '../../downloads/providers/content_providers.dart';
import '../../downloads/providers/download_providers.dart';

/// The source credit under the hadith screens ("HadeethEnc.com · v1.25.0",
/// as HadeethEnc's terms ask), with an update check where the source offers
/// one. One line per installed pack shown.
class HadithCreditBar extends ConsumerWidget {
  const HadithCreditBar({super.key, required this.packs});

  final List<InstalledPack> packs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (packs.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SakinaShape.space5,
        vertical: SakinaShape.space1,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.sk.rule)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [for (final p in packs) _CreditLine(pack: p)],
      ),
    );
  }
}

class _CreditLine extends ConsumerStatefulWidget {
  const _CreditLine({required this.pack});

  final InstalledPack pack;

  @override
  ConsumerState<_CreditLine> createState() => _CreditLineState();
}

class _CreditLineState extends ConsumerState<_CreditLine> {
  String? _message;
  bool _checking = false;

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _message = null;
    });
    String message;
    try {
      final r = await ref
          .read(contentPackActionsProvider)
          .checkForUpdate(widget.pack);
      message = switch (r.status) {
        UpdateStatus.upToDate => 'Up to date',
        UpdateStatus.available => 'Version ${r.latest} is available',
        UpdateStatus.unknown => 'Could not tell; try again later',
      };
    } catch (_) {
      message = 'Could not reach ${widget.pack.attribution}';
    }
    if (!mounted) return;
    setState(() {
      _checking = false;
      _message = message;
    });
  }

  Future<void> _update() async {
    final catalog = await ref.read(catalogProvider.future);
    final pack = catalog.pack(widget.pack.id);
    final latest = widget.pack.latestVersion;
    if (pack == null || latest == null) return;
    await ref.read(contentPackActionsProvider).update(pack, latest);
  }

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final pack = widget.pack;
    final progress = ref.watch(packInstallProgressProvider(pack.id));
    final busy = _checking || (progress?.busy ?? false);
    final status = progress?.phase == InstallPhase.failed
        ? (progress!.partial ? 'Categories missing' : 'Update failed')
        : busy && !_checking
        ? 'Updating…'
        : _message;
    return Row(
      children: [
        Icon(Icons.verified_outlined, size: 14, color: sk.brassText),
        const SizedBox(width: SakinaShape.space2),
        Expanded(
          child: Text(
            pack.credit,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: SakinaType.xs, color: sk.textMuted),
          ),
        ),
        if (status != null)
          Padding(
            padding: const EdgeInsets.only(right: SakinaShape.space2),
            child: Text(
              status,
              style: TextStyle(fontSize: SakinaType.xs, color: sk.textMuted),
            ),
          ),
        if (pack.hasUpdate)
          TextButton(
            onPressed: busy ? null : _update,
            child: Text('Update to v${pack.latestVersion}'),
          )
        else if (pack.updateCheckUrl != null)
          // A footer utility, not the screen's action: muted, so the
          // accent stays on what the reader is doing (design README: the
          // accent is for one or two things per screen).
          TextButton(
            onPressed: busy ? null : _check,
            style: TextButton.styleFrom(foregroundColor: sk.textMuted),
            child: const Text('Check for updates'),
          ),
      ],
    );
  }
}
