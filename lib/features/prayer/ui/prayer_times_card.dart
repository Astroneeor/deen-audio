import 'package:adhan/adhan.dart' show Prayer;
import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../data/prayer_alert_settings.dart';
import '../data/prayer_format.dart';
import '../data/prayer_schedule.dart';
import 'prayer_bell.dart';

/// Today's prayer times with the current prayer highlighted and the next
/// one badged, and — when [modeOf] is given — each prayer's alert bell.
/// Purely presentational: everything comes from the parameters.
class PrayerTimesCard extends StatelessWidget {
  final PrayerSchedule schedule;

  /// The alert mode shown on each bell; null hides the bells.
  final AlertMode Function(Prayer prayer)? modeOf;

  /// Called when a bell is clicked.
  final void Function(Prayer prayer)? onBell;

  const PrayerTimesCard({
    super.key,
    required this.schedule,
    this.modeOf,
    this.onBell,
  });

  @override
  Widget build(BuildContext context) {
    final date = schedule.date;
    final dateStr =
        '${_weekday(date.weekday)}, ${date.day} '
        '${_month(date.month)} ${date.year}';

    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 520;
        return Container(
          decoration: BoxDecoration(
            color: context.sk.surface,
            borderRadius: SakinaShape.radius,
            border: Border.all(color: context.sk.rule),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Text(
                  "$dateStr · shown in this device's time zone",
                  style: TextStyle(color: context.sk.textMuted, fontSize: 12),
                ),
              ),
              Divider(height: 1, color: context.sk.rule),
              _row(Prayer.fajr, 'Fajr', Icons.wb_twilight_outlined, compact),
              _row(Prayer.sunrise, 'Sunrise', Icons.wb_sunny_outlined, compact),
              _row(Prayer.dhuhr, 'Dhuhr', Icons.wb_sunny, compact),
              _row(Prayer.asr, 'Asr', Icons.filter_drama_outlined, compact),
              _row(
                Prayer.maghrib,
                'Maghrib',
                Icons.nights_stay_outlined,
                compact,
              ),
              _row(Prayer.isha, 'Isha', Icons.dark_mode_outlined, compact),
            ],
          ),
        );
      },
    );
  }

  Widget _row(Prayer prayer, String name, IconData icon, bool compact) {
    final isNext = schedule.next == prayer;
    final nextDay = isNext && schedule.nextIsOnAnotherDay;
    return _PrayerRow(
      name: name,
      // After Isha the upcoming Fajr is tomorrow's, so show that time.
      time: nextDay ? schedule.nextTime : schedule.today.timeOf(prayer),
      icon: icon,
      isCurrent: schedule.current == prayer,
      isNext: isNext,
      mode: modeOf?.call(prayer),
      compactBell: compact,
      onBell: onBell == null ? null : () => onBell!(prayer),
      nextLabel: nextDay && schedule.nextTime.isAfter(_endOf(schedule.date))
          ? 'Next · tomorrow'
          : 'Next',
    );
  }

  static DateTime _endOf(DateTime day) =>
      DateTime(day.year, day.month, day.day + 1);

  static String _weekday(int d) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][d - 1];
  static String _month(int m) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][m - 1];
}

class _PrayerRow extends StatelessWidget {
  final String name;
  final DateTime time;
  final IconData icon;
  final bool isCurrent;
  final bool isNext;
  final String nextLabel;
  final AlertMode? mode;
  final VoidCallback? onBell;
  final bool compactBell;

  const _PrayerRow({
    this.compactBell = false,
    this.mode,
    this.onBell,
    required this.name,
    required this.time,
    required this.icon,
    required this.isCurrent,
    required this.isNext,
    this.nextLabel = 'Next',
  });

  @override
  Widget build(BuildContext context) {
    final color = isCurrent
        ? context.sk.brassText
        : isNext
        ? context.sk.text
        : context.sk.textMuted;

    return Container(
      // Sakina: a 4 px brass edge marks the current period, a malachite
      // edge marks the next prayer.
      decoration: (isCurrent || isNext)
          ? BoxDecoration(
              color: isCurrent ? context.sk.raised : null,
              border: Border(
                left: BorderSide(
                  color: isCurrent ? context.sk.brass : context.sk.accentText,
                  width: 4,
                ),
              ),
            )
          : null,
      padding: EdgeInsets.symmetric(
        horizontal: 20,
        vertical: mode == null ? 14 : 6,
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 14),
          // The name and the badge share what the fixed parts (icon, time,
          // bell) leave: the name first, cut short only when even it does
          // not fit, then the badge in the rest. Nothing here can overflow.
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => Row(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth),
                    child: Text(
                      name,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: color,
                        fontSize: 14,
                        fontWeight: isCurrent
                            ? FontWeight.w700
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                  if (isNext)
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _NextBadge(nextLabel),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            formatClock(time),
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          if (mode != null) ...[
            const SizedBox(width: SakinaShape.space4),
            PrayerBell(
              prayerName: name,
              mode: mode!,
              onPressed: onBell ?? () {},
              compact: compactBell,
            ),
          ],
        ],
      ),
    );
  }
}

/// The "Next" pill beside the upcoming prayer's name.
class _NextBadge extends StatelessWidget {
  const _NextBadge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(left: 6),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: context.sk.accentFill,
      borderRadius: SakinaShape.radius,
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: context.sk.onAccent,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
