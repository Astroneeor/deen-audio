import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../data/reading_format.dart';
import '../data/reading_stats.dart';
import 'reading_progress_cards.dart';

/// Seven quiet columns: reading time on each of the last 7 local days.
/// Days without reading show a hairline, not an empty "missed" mark.
class ReadingWeekPanel extends StatelessWidget {
  const ReadingWeekPanel({super.key, required this.week});

  final List<DayReading> week;

  static const _barMax = 56.0;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final longest = week.fold(
      Duration.zero,
      (Duration m, d) => d.time > m ? d.time : m,
    );
    return ReadingPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ReadingCaption('Last 7 days'),
          const SizedBox(height: SakinaShape.space4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < week.length; i++)
                Expanded(
                  child: _DayColumn(
                    day: week[i],
                    isToday: i == week.length - 1,
                    height: longest == Duration.zero
                        ? 0
                        : _barMax * week[i].time.inSeconds / longest.inSeconds,
                    maxHeight: _barMax,
                    fill: sk.accentText,
                    hairline: sk.rule,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.day,
    required this.isToday,
    required this.height,
    required this.maxHeight,
    required this.fill,
    required this.hairline,
  });

  final DayReading day;
  final bool isToday;
  final double height, maxHeight;
  final Color fill, hairline;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final read = day.time > Duration.zero;
    final label =
        '${isToday ? 'Today' : weekdayName(day.day)}: '
        '${formatReadingTime(day.time)}';
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        label: label,
        child: Column(
          children: [
            SizedBox(
              height: maxHeight,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: 18,
                  height: read ? height.clamp(3.0, maxHeight) : 1,
                  decoration: BoxDecoration(
                    color: read ? fill : hairline,
                    borderRadius: SakinaShape.radius,
                  ),
                ),
              ),
            ),
            const SizedBox(height: SakinaShape.space2),
            Text(
              isToday ? 'Today' : weekdayInitial(day.day),
              style: TextStyle(
                fontSize: SakinaType.xs,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.normal,
                color: isToday ? sk.brassText : sk.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
