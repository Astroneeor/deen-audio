import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_info.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../updates/providers/update_providers.dart';
import 'sources_dialog.dart';

/// Opens [url] in the browser; if that fails, copies it and says so.
Future<void> openOrCopyLink(
  BuildContext context,
  WidgetRef ref,
  String url,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (await ref.read(linkOpenerProvider)(url)) return;
  await Clipboard.setData(ClipboardData(text: url));
  messenger?.showSnackBar(SnackBar(content: Text('Copied $url')));
}

/// About: the running version, and a quiet link when a newer one is out.
class VersionTile extends ConsumerWidget {
  const VersionTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final newer = ref.watch(updateControllerProvider).available;
    final muted = TextStyle(color: sk.textMuted, fontSize: 14);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Text('Version', style: muted),
          const SizedBox(width: 16),
          Expanded(
            child: newer == null
                ? const SizedBox.shrink()
                : Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () =>
                          openOrCopyLink(context, ref, AppInfo.releasesPage),
                      child: Text('Version $newer is available'),
                    ),
                  ),
          ),
          Text(AppInfo.version, style: muted),
        ],
      ),
    );
  }
}

/// About: the switch for the daily update check, off until the user turns
/// it on. Only shown where the app checks at all (not on web or store
/// builds).
class UpdateCheckTile extends ConsumerWidget {
  const UpdateCheckTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final on = ref.watch(updateControllerProvider).enabled;
    final set = ref.read(updateControllerProvider.notifier).setEnabled;
    return MergeSemantics(
      child: InkWell(
        onTap: () => set(!on),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Check for updates',
                      style: TextStyle(color: sk.textMuted, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Off unless you turn it on. When on, asks GitHub at '
                      'most once a day whether a newer version is out and '
                      'shows a link. Nothing is downloaded or installed.',
                      style: TextStyle(color: sk.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch(
                value: on,
                onChanged: set,
                activeThumbColor: sk.onAccent,
                activeTrackColor: sk.accentFill,
                inactiveThumbColor: sk.textMuted,
                inactiveTrackColor: sk.raised,
                trackOutlineColor: WidgetStatePropertyAll(sk.rule),
                focusColor: sk.focusRing.withValues(alpha: 0.24),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// About: a row that goes somewhere (feedback, sources and licences).
class AboutLinkTile extends StatelessWidget {
  const AboutLinkTile({
    super.key,
    required this.label,
    required this.detail,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String detail;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: sk.text, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: TextStyle(color: sk.textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(icon, size: 18, color: sk.textMuted),
          ],
        ),
      ),
    );
  }
}

/// About: "Send feedback" opens the project's issue page.
class FeedbackTile extends ConsumerWidget {
  const FeedbackTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AboutLinkTile(
    label: 'Send feedback',
    detail: 'Report a problem or suggest something. Opens the issue page.',
    icon: Icons.open_in_new,
    onTap: () => openOrCopyLink(context, ref, AppInfo.feedbackPage),
  );
}

/// About: "Sources & licences" lists every content source with its terms.
class SourcesTile extends StatelessWidget {
  const SourcesTile({super.key});

  @override
  Widget build(BuildContext context) => AboutLinkTile(
    label: 'Sources & licences',
    detail:
        'Where the Quran text, translation, recitations, hadith, adhkar '
        'and fonts come from, and their terms.',
    icon: Icons.chevron_right,
    onTap: () => showSourcesDialog(context),
  );
}
