import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/sakina_ornament.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../data/reading_format.dart';
import '../data/reading_stats.dart';

/// A Sakina panel: surface tone, hairline rule, 2 px corners.
class ReadingPanel extends StatelessWidget {
  const ReadingPanel({super.key, required this.child, this.accentEdge = false});

  final Widget child;

  /// Brass 4 px leading edge: marks "your current place".
  final bool accentEdge;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Container(
      decoration: BoxDecoration(
        color: sk.surface,
        borderRadius: SakinaShape.radius,
        border: Border.all(color: sk.rule),
      ),
      foregroundDecoration: accentEdge
          ? BoxDecoration(
              border: Border(left: BorderSide(color: sk.brass, width: 4)),
            )
          : null,
      padding: const EdgeInsets.all(SakinaShape.space5),
      child: child,
    );
  }
}

/// Small uppercase caption above a panel's content.
class ReadingCaption extends StatelessWidget {
  const ReadingCaption(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: SakinaType.xs - 1,
      letterSpacing: 1.2,
      fontWeight: FontWeight.w600,
      color: context.sk.textMuted,
    ),
  );
}

// ── Khatm ────────────────────────────────────────────────────────────────────

/// Ring + figures for progress through the current khatm.
class KhatmPanel extends StatelessWidget {
  const KhatmPanel({super.key, required this.khatm});
  final KhatmProgress khatm;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final muted = TextStyle(fontSize: SakinaType.xs, color: sk.textMuted);
    return ReadingPanel(
      child: Row(
        children: [
          SizedBox.square(
            dimension: 104,
            child: CustomPaint(
              painter: _RingPainter(khatm.fraction, sk.rule, sk.accentText),
              child: Center(
                child: Text(
                  formatPercent(khatm.fraction),
                  style: context.display(SakinaType.lg + 2),
                ),
              ),
            ),
          ),
          const SizedBox(width: SakinaShape.space5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ReadingCaption('Khatm'),
                const SizedBox(height: SakinaShape.space2),
                Text(
                  '${formatCount(khatm.ayahsCovered)} of '
                  '${formatCount(khatm.ayahsTotal)} ayahs',
                  style: context.display(SakinaType.md + 1),
                ),
                const SizedBox(height: SakinaShape.space1),
                Text(
                  '${khatm.surahsComplete} of ${khatm.surahsTotal} surahs '
                  'read in full',
                  style: muted,
                ),
                if (khatm.completed > 0) ...[
                  const SizedBox(height: SakinaShape.space3),
                  Row(
                    children: [
                      const SakinaStar(size: 12),
                      const SizedBox(width: SakinaShape.space2),
                      Flexible(
                        child: Text(
                          khatm.completed == 1
                              ? 'One khatm completed'
                              : '${khatm.completed} khatms completed',
                          style: TextStyle(
                            fontSize: SakinaType.xs,
                            color: sk.brassText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction, this.track, this.fill);
  final double fraction;
  final Color track, fill;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (fraction <= 0) return;
    // A sliver of progress still shows as a visible mark.
    final sweep = math.max(fraction.clamp(0.0, 1.0) * math.pi * 2, 0.04);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, paint..color = fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.track != track || old.fill != fill;
}

// ── Rhythm (streak + week total) ─────────────────────────────────────────────

/// Two quiet figures: consecutive days, and time over the last 7 days.
class RhythmPanel extends StatelessWidget {
  const RhythmPanel({super.key, required this.stats});
  final ReadingStats stats;

  @override
  Widget build(BuildContext context) {
    final days = stats.streakDays;
    return ReadingPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Figure(
            value: days == 0 ? '—' : '$days',
            label: days == 1 ? 'day in a row' : 'days in a row',
          ),
          const SizedBox(height: SakinaShape.space4),
          _Figure(
            value: formatReadingTime(stats.weekTotal),
            label: 'in the last 7 days',
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});
  final String value, label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: context.display(SakinaType.xl - 4)),
      Text(
        label,
        style: TextStyle(fontSize: SakinaType.xs, color: context.sk.textMuted),
      ),
    ],
  );
}
