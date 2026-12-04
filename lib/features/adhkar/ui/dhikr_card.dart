import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../data/adhkar_repository.dart';
import '../providers/adhkar_providers.dart';

/// A dhikr with its own counter: a tap, or Space / Enter while the card has
/// keyboard focus, counts one (those keys then don't reach the playback
/// shortcuts). Done once the count reaches the target.
class DhikrCard extends ConsumerWidget {
  const DhikrCard({super.key, required this.dhikr});

  final Dhikr dhikr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final said = ref.watch(dhikrCountsProvider.select((m) => m[dhikr.id] ?? 0));
    final done = said >= dhikr.count;
    void count() => ref.read(dhikrCountsProvider.notifier).tap(dhikr);

    return Focus(
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final k = event.logicalKey;
        if (k == LogicalKeyboardKey.space ||
            k == LogicalKeyboardKey.enter ||
            k == LogicalKeyboardKey.numpadEnter) {
          count();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return Semantics(
            button: true,
            label: 'Count, $said of ${dhikr.count}',
            child: Material(
              color: done ? sk.raised : sk.surface,
              shape: RoundedRectangleBorder(
                borderRadius: SakinaShape.radius,
                side: BorderSide(
                  color: focused ? sk.focusRing : sk.rule,
                  width: focused
                      ? SakinaShape.ruleStrong
                      : SakinaShape.ruleHair,
                ),
              ),
              child: InkWell(
                canRequestFocus: false,
                onTap: () {
                  Focus.of(context).requestFocus();
                  count();
                },
                borderRadius: SakinaShape.radius,
                hoverColor: sk.raised.withValues(alpha: 0.6),
                child: Padding(
                  padding: EdgeInsets.all(context.isCompact ? 14 : 18),
                  child: _body(context, said, done),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, int said, bool done) {
    final sk = context.sk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Directionality(
          textDirection: TextDirection.rtl,
          child: Text(
            dhikr.arabic,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: AppFonts.quranText,
              fontSize: context.isCompact ? 22 : 20,
              height: 1.9,
              color: sk.text,
            ),
          ),
        ),
        if (dhikr.transliteration case final t?) ...[
          const SizedBox(height: 8),
          Text(
            t,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: sk.textMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
        if (dhikr.translation case final t?) ...[
          const SizedBox(height: 6),
          Text(
            t,
            style: TextStyle(fontSize: 13, height: 1.55, color: sk.textMuted),
          ),
        ],
        const SizedBox(height: SakinaShape.space3),
        Row(
          children: [
            Icon(
              done ? Icons.check_circle : Icons.touch_app_outlined,
              size: 16,
              color: done ? sk.accentText : sk.textMuted,
            ),
            const SizedBox(width: SakinaShape.space2),
            Text(
              '$said / ${dhikr.count}',
              style: TextStyle(
                fontSize: SakinaType.sm,
                fontWeight: FontWeight.w600,
                color: done ? sk.accentText : sk.text,
              ),
            ),
            const SizedBox(width: SakinaShape.space3),
            Expanded(
              child: LinearProgressIndicator(
                value: said / dhikr.count,
                minHeight: 2,
                color: sk.accentText,
                backgroundColor: sk.rule,
              ),
            ),
            if (dhikr.count > 1) ...[
              const SizedBox(width: SakinaShape.space3),
              Text(
                '×${dhikr.count}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: sk.brassText,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
