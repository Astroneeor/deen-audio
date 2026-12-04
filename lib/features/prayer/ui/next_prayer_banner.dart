import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../data/prayer_alert_settings.dart';
import '../data/prayer_format.dart';
import 'prayer_bell.dart';

/// The next prayer, a live countdown to it and how it will be announced.
/// While the athan is sounding it offers "Stop athan".
class NextPrayerBanner extends StatelessWidget {
  const NextPrayerBanner({
    super.key,
    required this.name,
    required this.time,
    required this.mode,
    required this.now,
    required this.athanPlaying,
    required this.onStopAthan,
    this.notifications = true,
  });

  /// Whether this platform shows notifications; a browser does not, so
  /// none is promised there.
  final bool notifications;

  final String name;
  final DateTime time;
  final AlertMode mode;
  final DateTime Function() now;
  final bool athanPlaying;
  final VoidCallback onStopAthan;

  String get _alertLine {
    final at = 'at ${formatClock(time)}';
    return switch (mode) {
      AlertMode.silent when notifications => 'Notification $at',
      AlertMode.off || AlertMode.silent => 'No alert for $name',
      AlertMode.chime when notifications => 'Notification and chime $at',
      AlertMode.chime => 'Chime $at',
      AlertMode.athan => 'Athan $at',
    };
  }

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: sk.surface,
        borderRadius: SakinaShape.radius,
        border: Border.all(color: sk.rule),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final info = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'NEXT PRAYER',
                style: TextStyle(
                  color: sk.brassText,
                  fontSize: SakinaType.xs,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: SakinaShape.space1),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: name, style: context.display(SakinaType.xl)),
                    TextSpan(
                      text: '  ${formatClock(time)}',
                      style: TextStyle(
                        color: sk.textMuted,
                        fontSize: SakinaType.lg,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SakinaShape.space1),
              Row(
                children: [
                  Icon(mode.icon, size: 16, color: sk.textMuted),
                  const SizedBox(width: SakinaShape.space2),
                  Flexible(
                    child: Text(
                      _alertLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: sk.textMuted,
                        fontSize: SakinaType.xs + 1,
                      ),
                    ),
                  ),
                ],
              ),
              if (athanPlaying) ...[
                const SizedBox(height: SakinaShape.space3),
                FilledButton.icon(
                  onPressed: onStopAthan,
                  icon: const Icon(Icons.stop_rounded, size: 18),
                  label: const Text('Stop athan'),
                ),
              ],
            ],
          );
          final countdown = _Countdown(target: time, now: now);
          if (box.maxWidth < 480) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                info,
                const SizedBox(height: SakinaShape.space2),
                countdown,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: SakinaShape.space4),
              countdown,
            ],
          );
        },
      ),
    );
  }
}

/// "in 2 h 05 min", refreshed every second.
class _Countdown extends StatefulWidget {
  const _Countdown({required this.target, required this.now});

  final DateTime target;
  final DateTime Function() now;

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.target.difference(widget.now());
    return Semantics(
      label: 'Next prayer ${formatCountdown(left)}',
      excludeSemantics: true,
      child: Text(
        formatCountdown(left),
        style: context.display(SakinaType.lg + 2, color: context.sk.accentText),
      ),
    );
  }
}
