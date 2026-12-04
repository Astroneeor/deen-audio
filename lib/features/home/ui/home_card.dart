import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/sakina_tokens.dart';

/// One "Continue" card on Home: a small label, a title, a detail line and a
/// primary action. The whole card is one button (hover, focus and press
/// states; Enter/Space activate it); [action] names what it does. A
/// [footnote] is a second, smaller control of its own inside the card.
class HomeCard extends StatelessWidget {
  const HomeCard({
    super.key,
    required this.label,
    required this.icon,
    required this.title,
    required this.detail,
    required this.action,
    required this.onTap,
    this.arabic,
    this.detailMaxLines = 1,
    this.footnote,
  });

  final String label;
  final IconData icon;
  final String title;

  /// Optional Arabic line under the title (a surah name), RTL.
  final String? arabic;
  final String detail;

  /// Lines [detail] may take; one unless the card has room to spare.
  final int detailMaxLines;

  /// A small link under the detail line (e.g. "Change reciter"). It gets
  /// the free room above the action, so its tap area can be a full 44 px
  /// without making the card taller.
  final Widget? footnote;
  final String action;
  final VoidCallback onTap;

  /// Height at the standard text size; it grows with the OS text scale so
  /// larger text is not cut off.
  static const double height = 184;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Semantics(
      button: true,
      label: '$label: $title. $action',
      excludeSemantics: footnote == null,
      child: Material(
        color: sk.surface,
        shape: RoundedRectangleBorder(
          borderRadius: SakinaShape.radius,
          side: BorderSide(color: sk.rule),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: sk.raised,
          child: Container(
            height: math.max(
              height,
              MediaQuery.textScalerOf(context).scale(height),
            ),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: sk.brass, width: 2)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 16, color: sk.brassText),
                    const SizedBox(width: SakinaShape.space2),
                    Flexible(
                      child: Text(
                        label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: SakinaType.xs - 1,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          color: sk.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SakinaShape.space3),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.display(SakinaType.lg),
                ),
                if (arabic != null)
                  Text(
                    arabic!,
                    maxLines: 1,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppFonts.quranText,
                      fontSize: SakinaType.md,
                      // The face's own line height: room for its tails.
                      height: kTextHeightNone,
                      color: sk.brassText,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  maxLines: detailMaxLines,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: sk.textMuted),
                ),
                if (footnote == null)
                  const Spacer()
                else
                  Expanded(
                    child: Align(alignment: Alignment.topLeft, child: footnote),
                  ),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        action,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: sk.accentText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: sk.accentText,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
