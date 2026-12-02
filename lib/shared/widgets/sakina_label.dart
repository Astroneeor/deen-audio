import 'package:flutter/material.dart';

import '../../core/theme/sakina_tokens.dart';

/// A metadata label: bold, widely tracked capitals (read as small caps),
/// brass by default. Used for section heads, the reciter on now playing and
/// other short metadata; never for sentences.
class SakinaLabel extends StatelessWidget {
  const SakinaLabel(
    this.text, {
    super.key,
    this.color,
    this.size = SakinaType.meta,
    this.maxLines = 1,
    this.textAlign,
  });

  final String text;
  final Color? color;
  final double size;
  final int maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    textAlign: textAlign,
    // Screen readers get the words as written, not spelled-out capitals.
    semanticsLabel: text,
    style: context.metaLabel(color: color, size: size),
  );
}
