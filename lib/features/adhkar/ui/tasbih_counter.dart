import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';

/// Full-screen tasbih counter dialog.
/// Show via [showTasbihCounter].
void showTasbihCounter(BuildContext context) {
  showGeneralDialog<void>(
    context: context,
    barrierColor: context.sk.bg.withValues(alpha: 0.95),
    barrierDismissible: false,
    transitionDuration: const Duration(milliseconds: 200),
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

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _pulseAnim = Tween<double>(
      begin: 1.0,
      end: 1.12,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOut));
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
      body: GestureDetector(
        onTap: _reached ? null : _increment,
        behavior: HitTestBehavior.opaque,
        child: SizedBox.expand(
          child: Column(
            children: [
              // Close button
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: IconButton(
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
                          : 'Tap anywhere to count',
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
                padding: const EdgeInsets.fromLTRB(40, 0, 40, 48),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Target presets
                    for (final t in _presets) ...[
                      _TargetChip(
                        label: t == null ? '∞' : '$t',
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
      ),
    );
  }
}

class _TargetChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TargetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? context.sk.accentText.withValues(alpha: 0.15)
              : context.sk.raised,
          borderRadius: SakinaShape.radius,
          border: Border.all(
            color: selected ? context.sk.accentText : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: selected ? context.sk.accentText : context.sk.textMuted,
          ),
        ),
      ),
    );
  }
}
