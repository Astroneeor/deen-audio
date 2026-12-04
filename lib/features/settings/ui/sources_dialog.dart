import 'package:flutter/material.dart';

import '../../../core/config/app_info.dart';
import '../../../core/theme/sakina_tokens.dart';
import 'credit_tiles.dart';

/// Opens "Sources & licences": every content source the app ships or
/// fetches, with its terms and link, and the open-source licences of the
/// code it is built from.
Future<void> showSourcesDialog(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const _SourcesDialog());

class _SourcesDialog extends StatelessWidget {
  const _SourcesDialog();

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    return Dialog(
      backgroundColor: sk.surface,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 640, maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sources & licences',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.display(SakinaType.lg),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close, size: 20),
                    color: sk.textMuted,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: sk.rule),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final credit in appCredits) ...[
                    CreditTile(credit),
                    Divider(
                      height: 1,
                      color: sk.ruleSoft,
                      indent: 16,
                      endIndent: 16,
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: const _LicencesRow(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The closing line and the button to the open-source licences: side by
/// side when there is room, the button under the sentence on a phone.
class _LicencesRow extends StatelessWidget {
  const _LicencesRow();

  @override
  Widget build(BuildContext context) {
    final text = Text(
      'Deen Audio is built with Flutter and other open-source software.',
      style: TextStyle(color: context.sk.textMuted, fontSize: 12),
    );
    final button = OutlinedButton(
      onPressed: () => showLicensePage(
        context: context,
        applicationName: 'Deen Audio',
        applicationVersion: AppInfo.version,
      ),
      child: const Text('Open-source licences'),
    );
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < 480
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [text, const SizedBox(height: 8), button],
            )
          : Row(
              children: [
                Expanded(child: text),
                const SizedBox(width: 12),
                button,
              ],
            ),
    );
  }
}
