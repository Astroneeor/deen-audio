import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../layout/compact_layout.dart';

/// An icon button for the compact layout: at least 44 px square whatever the
/// platform's visual density, with a tooltip (shown on long press).
class CompactIconButton extends StatelessWidget {
  const CompactIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.color,
    this.iconSize = 22,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      iconSize: iconSize,
      color: color ?? context.sk.textMuted,
      visualDensity: VisualDensity.standard,
      constraints: const BoxConstraints(
        minWidth: compactTapTarget,
        minHeight: compactTapTarget,
      ),
    );
  }
}

/// The compact layout's top app bar: an optional back button, the title and
/// actions, padded below the notch.
///
/// The title is never cut short: one that does not fit beside the buttons
/// wraps onto more lines and the bar grows (checked down to 320 px). Pass
/// [titleWidget] for a title that is not plain Latin text (an Arabic surah
/// name sets its own direction and font).
///
/// The shell shows one of these for every tab (see `CompactShellBar`); a
/// screen that needs its own title, back button or actions asks for them
/// with `CompactTopBarOverride` rather than drawing a second bar.
class CompactTopBar extends StatelessWidget {
  const CompactTopBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.onBack,
    this.actions = const [],
  });

  /// Least height of the bar, without the notch padding.
  static const double minHeight = 56;

  final String title;

  /// Shown instead of [title] (which is then the semantic label only).
  final Widget? titleWidget;

  /// Shows a back button that calls this.
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Material(
      color: sk.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: sk.rule)),
        ),
        child: SafeArea(
          bottom: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: EdgeInsets.only(
                left: onBack == null ? SakinaShape.space4 : SakinaShape.space1,
                right: SakinaShape.space1,
              ),
              child: Row(
                children: [
                  if (onBack != null)
                    CompactIconButton(
                      tooltip: 'Back',
                      icon: Icons.arrow_back,
                      onPressed: onBack,
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SakinaShape.space1,
                        vertical: SakinaShape.space2,
                      ),
                      child: Semantics(
                        header: true,
                        label: titleWidget == null ? null : title,
                        child:
                            titleWidget ??
                            Text(title, style: context.display(SakinaType.lg)),
                      ),
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
