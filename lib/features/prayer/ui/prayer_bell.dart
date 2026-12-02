import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../data/prayer_alert_settings.dart';

/// Icon and short label for each alert mode.
extension AlertModeLook on AlertMode {
  IconData get icon => switch (this) {
    AlertMode.off => Icons.notifications_off_outlined,
    AlertMode.silent => Icons.notifications_none_outlined,
    AlertMode.chime => Icons.notifications_active_outlined,
    AlertMode.athan => Icons.campaign_outlined,
  };

  String get shortLabel => switch (this) {
    AlertMode.off => 'Off',
    AlertMode.silent => 'Notify',
    AlertMode.chime => 'Chime',
    AlertMode.athan => 'Athan',
  };
}

/// The per-prayer bell: shows the alert mode; a click moves to the next one
/// (silent → chime → athan → off). Keyboard focusable, with hover, focus and
/// pressed states from the button theme.
class PrayerBell extends StatelessWidget {
  const PrayerBell({
    super.key,
    required this.prayerName,
    required this.mode,
    required this.onPressed,
    this.compact = false,
  });

  /// Icon only (narrow layouts); the tooltip still names the mode.
  final bool compact;

  final String prayerName;
  final AlertMode mode;
  final VoidCallback onPressed;

  static const width = 104.0;
  static const compactWidth = 44.0;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final on = mode != AlertMode.off;
    final color = mode.hasSound ? sk.accentText : (on ? sk.text : sk.textMuted);
    final icon = AnimatedSwitcher(
      duration: SakinaShape.fade,
      child: Icon(mode.icon, key: ValueKey(mode), size: 18),
    );
    final style =
        TextButton.styleFrom(
          foregroundColor: color,
          alignment: compact ? Alignment.center : Alignment.centerLeft,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 0 : 10,
            vertical: 8,
          ),
          minimumSize: const Size(compactWidth, 36),
          textStyle: const TextStyle(
            fontFamily: SakinaType.text,
            fontSize: SakinaType.xs + 1,
            fontWeight: FontWeight.w600,
          ),
          shape: const RoundedRectangleBorder(borderRadius: SakinaShape.radius),
        ).copyWith(
          side: WidgetStateProperty.resolveWith(
            (states) => BorderSide(
              color: states.contains(WidgetState.focused)
                  ? sk.focusRing
                  : (on ? sk.rule : Colors.transparent),
              width: states.contains(WidgetState.focused) ? 2 : 1,
            ),
          ),
        );
    return Tooltip(
      message: '$prayerName: ${mode.label}. Click for ${mode.next.label}.',
      waitDuration: const Duration(milliseconds: 500),
      child: Semantics(
        button: true,
        label: '$prayerName alert, ${mode.label}',
        excludeSemantics: true,
        child: SizedBox(
          width: compact ? compactWidth : width,
          child: compact
              ? TextButton(onPressed: onPressed, style: style, child: icon)
              : TextButton.icon(
                  onPressed: onPressed,
                  style: style,
                  icon: icon,
                  label: Text(mode.shortLabel),
                ),
        ),
      ),
    );
  }
}
