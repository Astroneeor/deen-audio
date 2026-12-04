import 'package:flutter/material.dart';

import 'compact_layout.dart';

/// The space left around a dialog in the compact (phone) layout.
const double compactDialogInset = 12;

/// Makes every dialog below it use the window's full width (less a small
/// margin) in the compact (phone) layout, where the desktop's 40 px margins
/// would leave a text field too little room above the on-screen keyboard.
/// A dialog already moves up out of the keyboard's way and scrolls what
/// does not fit. A wider window is left exactly as it was.
class CompactDialogs extends StatelessWidget {
  const CompactDialogs({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!context.isCompact) return child;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        dialogTheme: theme.dialogTheme.copyWith(
          insetPadding: const EdgeInsets.all(compactDialogInset),
        ),
      ),
      child: child,
    );
  }
}
