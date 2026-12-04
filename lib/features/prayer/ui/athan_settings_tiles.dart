import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../data/prayer_alert_settings.dart';
import '../data/prayer_format.dart';
import '../providers/athan_settings_providers.dart';

/// A settings row: icon, label, optional hint, and a trailing control.
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    required this.trailing,
    this.hint,
  });

  final IconData icon;
  final String label;
  final String? hint;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: sk.text, fontSize: 14)),
        if (hint != null)
          Text(hint!, style: TextStyle(color: sk.textMuted, fontSize: 12)),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: LayoutBuilder(
        builder: (context, box) {
          final iconBox = Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Icon(icon, color: sk.textMuted, size: 18),
          );
          // Narrow: the control goes under the label instead of beside it.
          if (box.maxWidth < 520) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                iconBox,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [text, const SizedBox(height: 4), trailing],
                  ),
                ),
              ],
            );
          }
          return Row(
            children: [
              iconBox,
              Expanded(child: text),
              const SizedBox(width: 16),
              trailing,
            ],
          );
        },
      ),
    );
  }
}

/// Settings tile: a reminder N minutes before each prayer that has an alert.
/// The reminder is a notification: Settings leaves this tile out where
/// there are none (a browser).
class PrayerReminderTile extends ConsumerWidget {
  const PrayerReminderTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final minutes = ref.watch(
      prayerAlertSettingsProvider.select((s) => s.reminderMinutes),
    );
    final choices = {...PrayerAlertSettings.reminderChoices, minutes}.toList()
      ..sort();
    return _Row(
      icon: Icons.alarm_outlined,
      label: 'Reminder before each prayer',
      hint: 'A quiet notification ahead of each prayer that has an alert',
      trailing: DropdownButton<int>(
        value: minutes,
        dropdownColor: context.sk.surface,
        underline: const SizedBox(),
        style: TextStyle(
          fontFamily: SakinaType.text,
          color: context.sk.text,
          fontSize: 13,
        ),
        onChanged: (v) {
          if (v != null) {
            ref
                .read(prayerAlertSettingsProvider.notifier)
                .setReminderMinutes(v);
          }
        },
        items: [
          for (final m in choices)
            DropdownMenuItem(
              value: m,
              child: Text(m == 0 ? 'Off' : '$m min before'),
            ),
        ],
      ),
    );
  }
}

/// Settings tile: resume what was playing once the athan ends.
class ResumeAfterAthanTile extends ConsumerWidget {
  const ResumeAfterAthanTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resume = ref.watch(
      prayerAlertSettingsProvider.select((s) => s.resumeAfterAthan),
    );
    return _Row(
      icon: Icons.playlist_play_outlined,
      label: 'Resume playback after the athan',
      hint:
          'Recitation is paused while the athan plays; the chime plays '
          'over it',
      trailing: Switch(
        value: resume,
        onChanged: ref
            .read(prayerAlertSettingsProvider.notifier)
            .setResumeAfterAthan,
      ),
    );
  }
}

/// Settings tile: quiet hours, when alerts are notifications only (in a
/// browser, where there are no notifications: when nothing sounds).
class QuietHoursTile extends ConsumerWidget {
  const QuietHoursTile({super.key});

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    QuietHours quiet, {
    required bool start,
  }) async {
    final minute = start ? quiet.startMinute : quiet.endMinute;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      helpText: start ? 'Quiet from' : 'Quiet until',
    );
    if (picked == null) return;
    final m = picked.hour * 60 + picked.minute;
    await ref
        .read(prayerAlertSettingsProvider.notifier)
        .setQuietHours(
          start ? quiet.copyWith(startMinute: m) : quiet.copyWith(endMinute: m),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quiet = ref.watch(
      prayerAlertSettingsProvider.select((s) => s.quietHours),
    );
    final notifier = ref.read(prayerAlertSettingsProvider.notifier);
    final notifies = ref.watch(
      platformCapabilitiesProvider.select((c) => c.hasLocalNotifications),
    );
    Widget time(bool start) => TextButton(
      onPressed: quiet.enabled
          ? () => _pick(context, ref, quiet, start: start)
          : null,
      style: TextButton.styleFrom(
        foregroundColor: context.sk.accentText,
        shape: const RoundedRectangleBorder(borderRadius: SakinaShape.radius),
      ),
      child: Text(
        formatMinuteOfDay(start ? quiet.startMinute : quiet.endMinute),
      ),
    );
    return _Row(
      icon: Icons.do_not_disturb_on_outlined,
      label: 'Quiet hours',
      hint: notifies
          ? 'No chime, athan or reminders — prayer notifications only'
          : 'No chime or athan during these hours',
      // The switch drops under the times where one line is too narrow.
      trailing: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              time(true),
              Text('–', style: TextStyle(color: context.sk.textMuted)),
              time(false),
            ],
          ),
          Switch(
            value: quiet.enabled,
            onChanged: (v) =>
                notifier.setQuietHours(quiet.copyWith(enabled: v)),
          ),
        ],
      ),
    );
  }
}
