import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_log.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/sakina_label.dart';
import '../../prayer/ui/alerts_need_app_note.dart';
import '../../prayer/ui/athan_settings_tiles.dart';
import '../../prayer/ui/athan_sound_tile.dart';
import '../../account/ui/account_tile.dart';
import '../../updates/providers/update_providers.dart';
import 'about_tiles.dart';
import 'font_size_tile.dart';
import 'keep_in_tray_tile.dart';
import 'theme_tile.dart';
import 'library_folder_tile.dart';
import 'log_folder_tile.dart';
import 'location_tile.dart';
import 'reciter_tile.dart';

/// Settings screen — appearance, optional account + sync, library folder,
/// prayer location, Quran font size, about (version, feedback, and the
/// content sources with their licences).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // What this platform cannot do (the web app has no tray and no folder
    // access) is left out rather than shown disabled.
    final caps = ref.watch(platformCapabilitiesProvider);
    // Nor does a phone-sized window offer the desktop-only settings.
    final compact = context.isCompact;
    final storage = ref.watch(databaseStorageProvider);
    final checksUpdates = ref.watch(
      updateControllerProvider.select((u) => u.supported),
    );
    return SingleChildScrollView(
      padding: compact
          ? const EdgeInsets.all(SakinaShape.space4)
          : const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A phone has the title in its top bar.
          if (!compact) ...[
            _heading(context, 'Settings'),
            const SizedBox(height: 28),
          ],

          // ── Library ─────────────────────────────────────────────────────────
          _section(context, 'Appearance', [const ThemeChoiceTile()]),
          const SizedBox(height: 24),
          if (caps.hasTray && !compact) ...[
            _section(context, 'Desktop', [const KeepInTrayTile()]),
            const SizedBox(height: 24),
          ],
          if (caps.canScanFolders && !compact) ...[
            _section(context, 'Library', [const LibraryFolderTile()]),
            const SizedBox(height: 24),
          ],

          // ── Prayer ──────────────────────────────────────────────────────────
          _section(context, 'Prayer Times', [const LocationTile()]),
          const SizedBox(height: 24),
          // A reminder is a notification: a browser has none to offer.
          _section(
            context,
            caps.hasLocalNotifications ? 'Athan & Reminders' : 'Athan & Alerts',
            [
              const AlertsNeedAppNote(),
              const AthanSoundTile(),
              if (caps.hasLocalNotifications) const PrayerReminderTile(),
              const ResumeAfterAthanTile(),
              const QuietHoursTile(),
            ],
          ),
          const SizedBox(height: 24),

          // ── Quran ───────────────────────────────────────────────────────────
          _section(context, 'Quran', [
            const FontSizeTile(),
            const DefaultReciterTile(),
          ]),
          const SizedBox(height: 24),

          // ── Account (optional sign-in + sync) ───────────────────────────────
          _section(context, 'Account & sync', [const AccountTile()]),
          const SizedBox(height: 24),

          // ── About ────────────────────────────────────────────────────────────
          _section(context, 'About', [
            const VersionTile(),
            if (checksUpdates) const UpdateCheckTile(),
            const FeedbackTile(),
            const SourcesTile(),
            if (caps.hasLogFolder && ref.watch(appLogProvider).folder != null)
              const LogFolderTile(),
            if (storage != null) _infoTile(context, 'Storage', storage.label),
          ]),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, String text) =>
      Text(text, style: context.display(SakinaType.xl));

  Widget _section(BuildContext context, String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SakinaLabel(title),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: context.sk.surface,
            borderRadius: SakinaShape.radius,
            border: Border.all(color: context.sk.rule),
          ),
          child: Column(
            children: [
              for (int i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1)
                  Divider(
                    height: 1,
                    color: context.sk.ruleSoft,
                    indent: 16,
                    endIndent: 16,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoTile(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(color: context.sk.textMuted, fontSize: 14),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.sk.textMuted, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
