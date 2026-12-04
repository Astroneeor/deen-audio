import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../settings/providers/settings_providers.dart';
import '../data/prayer_format.dart';
import '../providers/athan_providers.dart';
import '../providers/athan_settings_providers.dart';
import '../providers/prayer_providers.dart';
import 'next_prayer_banner.dart';
import 'prayer_place.dart';
import 'prayer_times_card.dart';
import 'qiblah_card.dart';

/// Prayer times + Qiblah direction screen.
class PrayerScreen extends ConsumerWidget {
  const PrayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(locationSettingsProvider);
    final hasLocation = location.hasLocation;
    final schedule = ref.watch(prayerScheduleProvider);
    final qiblahDir = ref.watch(qiblahDirectionProvider);
    final alerts = ref.watch(prayerAlertSettingsProvider);
    final athanPlaying = ref.watch(athanPlayingProvider).valueOrNull ?? false;

    final compact = context.isCompact;
    return SingleChildScrollView(
      padding: EdgeInsets.all(compact ? SakinaShape.space4 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A phone has the title in its top bar.
          if (!compact)
            Text('Prayer Times', style: context.display(SakinaType.xl)),
          if (hasLocation) PrayerPlaceLine(location: location),
          if (!compact || hasLocation) const SizedBox(height: 20),

          if (!hasLocation)
            const SetCityCard()
          else if (schedule == null)
            const _NoticeCard(
              icon: Icons.error_outline,
              title: 'Prayer times unavailable here',
              message:
                  'Times cannot be calculated for the saved '
                  'coordinates on this date (for example inside the polar '
                  'circles, where the sun may not rise or set). Check the '
                  'location in Settings.',
              showSettingsButton: true,
            )
          else ...[
            NextPrayerBanner(
              name: prayerName(schedule.next),
              time: schedule.nextTime,
              mode: alerts.modeOf(schedule.next),
              now: ref.watch(clockProvider),
              athanPlaying: athanPlaying,
              onStopAthan: () => ref.read(athanControllerProvider).stop(),
              notifications: ref.watch(
                platformCapabilitiesProvider.select(
                  (c) => c.hasLocalNotifications,
                ),
              ),
            ),
            const SizedBox(height: SakinaShape.space4),
            PrayerTimesCard(
              schedule: schedule,
              modeOf: alerts.modeOf,
              onBell: ref.read(prayerAlertSettingsProvider.notifier).cycle,
            ),
            const SizedBox(height: SakinaShape.space3),
            CalculatedTimesNote(methodName: location.methodName),
            const _AlertsFootnote(),
          ],

          const SizedBox(height: 28),

          Text('Qiblah', style: context.display(20)),
          const SizedBox(height: 16),
          QiblahCard(direction: qiblahDir),
        ],
      ),
    );
  }
}

// ── Alerts footnote ──────────────────────────────────────────────────────────

class _AlertsFootnote extends StatelessWidget {
  const _AlertsFootnote();

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(color: context.sk.textMuted, fontSize: 12);
    return Row(
      children: [
        Icon(Icons.info_outline, size: 16, color: context.sk.textMuted),
        const SizedBox(width: SakinaShape.space2),
        Expanded(
          child: Text(
            context.isCompact
                ? 'Tap a bell to change its alert. Alerts sound only while '
                      'Deen Audio is open.'
                : 'Click a bell to change its alert. Alerts sound only while '
                      'Deen Audio is running, open or in the tray.',
            style: muted,
          ),
        ),
        TextButton(
          onPressed: () => context.go(AppRoutes.settings),
          style: TextButton.styleFrom(foregroundColor: context.sk.accentText),
          child: const Text('Alert settings'),
        ),
      ],
    );
  }
}

// ── Notice card (no location / not computable) ───────────────────────────────

class _NoticeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final bool showSettingsButton;

  const _NoticeCard({
    required this.icon,
    required this.title,
    required this.message,
    this.showSettingsButton = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.sk.surface,
        borderRadius: SakinaShape.radius,
        border: Border.all(color: context.sk.rule),
      ),
      child: Row(
        children: [
          Icon(icon, color: context.sk.textMuted, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: context.sk.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(color: context.sk.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          if (showSettingsButton)
            TextButton(
              onPressed: () => context.go(AppRoutes.settings),
              style: TextButton.styleFrom(
                foregroundColor: context.sk.accentText,
              ),
              child: const Text('Settings'),
            ),
        ],
      ),
    );
  }
}
