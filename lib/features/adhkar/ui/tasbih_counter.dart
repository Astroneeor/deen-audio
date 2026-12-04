import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import 'tasbih_target_chip.dart';

/// Full-screen tasbih counter dialog.
/// Show via [showTasbihCounter].
///
/// A tap anywhere counts, and so do Space and Enter (unless Tab has moved
/// focus to one of its buttons, which then takes the key). Esc closes it.
/// While it is open Space counts and does not play / pause.
void showTasbihCounter(BuildContext context) {
  showGeneralDialog<void>(
    context: context,
    barrierColor: context.sk.bg.withValues(alpha: 0.95),
    // The page covers the barrier (a click counts) and closes on Esc itself.
    barrierDismissible: false,
    transitionDuration: SakinaShape.fade,
    transitionBuilder: (_, anim, __, child) =>
        FadeTransition(opacity: anim, child: child),
    pageBuilder: (ctx, _, __) => const _TasbihPage(),
  );
}

class _TasbihPage extends StatefulWidget {
  const _TasbihPage();
  @override
  State<_TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<_TasbihPage>
    with SingleTickerProviderStateMixin {
  int _count = 0;

  /// Number of repetitions to stop at; null = count without limit (∞).
  int? _target = 33;

  bool get _reached => _target != null && _count >= _target!;

  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  static const List<int?> _presets = [33, 99, null];

  static final _countKeys = {
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
  };

  /// Esc closes. Space / Enter count while the page itself has focus (a
  /// held key counts once); with focus on a button they are left to it.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (event is KeyDownEvent) Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    if (!node.hasPrimaryFocus || !_countKeys.contains(event.logicalKey)) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent && !_reached) _increment();
    return KeyEventResult.handled;
  }

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: SakinaShape.settle);
    _pulseAnim = Tween<double>(
      begin: 1.0,
      end: 1.12,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: SakinaShape.ease));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _increment() {
    setState(() => _count++);
    _pulseCtrl.forward(from: 0);
  }

  void _reset() {
    setState(() => _count = 0);
  }

  void _setTarget(int? t) {
    setState(() {
      _target = t;
      _count = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    final progress = target == null ? 0.0 : (_count / target).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Focus(
        autofocus: true,
        onKeyEvent: _onKey,
        // Clear of a phone's notch and home indicator.
        child: SafeArea(child: _page(context, target, progress)),
      ),
    );
  }

  Widget _page(BuildContext context, int? target, double progress) {
    final compact = context.isCompact;
    return GestureDetector(
      onTap: _reached ? null : _increment,
      behavior: HitTestBehavior.opaque,
      child: SizedBox.expand(
        child: Column(
          children: [
            // Close button
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(compact ? 8 : 20),
                child: IconButton(
                  tooltip: compact ? 'Close' : 'Close (Esc)',
                  icon: const Icon(Icons.close),
                  color: context.sk.textMuted,
                  iconSize: 22,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),

            // Count, progress and hint — centred in the remaining space.
            // The number scales down instead of overflowing when the
            // window is short.
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ScaleTransition(
                        scale: _pulseAnim,
                        child: Text(
                          '$_count',
                          style: TextStyle(
                            fontSize: 96,
                            fontWeight: FontWeight.w300,
                            color: _reached
                                ? context.sk.accentText
                                : context.sk.text,
                            letterSpacing: -4,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Progress towards the target (hidden when unlimited)
                  Visibility(
                    visible: target != null,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 60),
                      child: ClipRRect(
                        borderRadius: SakinaShape.radius,
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: context.sk.raised,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            context.sk.accentText,
                          ),
                          minHeight: 3,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  Text(
                    _reached
                        ? 'Complete! Tap reset to continue.'
                        : compact
                        ? 'Tap anywhere to count'
                        : 'Tap anywhere or press Space to count',
                    style: TextStyle(
                      color: _reached
                          ? context.sk.accentText
                          : context.sk.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            // Target + reset controls
            Padding(
              padding: compact
                  ? const EdgeInsets.fromLTRB(12, 0, 12, 24)
                  : const EdgeInsets.fromLTRB(40, 0, 40, 48),
              // One row; in a narrow window Reset drops to a second line.
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: SakinaShape.space2,
                children: [
                  // Target presets
                  for (final t in _presets) ...[
                    TasbihTargetChip(
                      target: t,
                      selected: _target == t,
                      onTap: () => _setTarget(t),
                    ),
                    const SizedBox(width: 8),
                  ],
                  const SizedBox(width: 8),
                  // Reset
                  TextButton.icon(
                    onPressed: _reset,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Reset'),
                    style: TextButton.styleFrom(
                      foregroundColor: context.sk.textMuted,
                      textStyle: const TextStyle(
                        fontFamily: SakinaType.text,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
