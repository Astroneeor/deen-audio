import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/ayah.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/widgets/sakina_glow.dart';
import '../providers/quran_search_providers.dart';

/// Wraps the reader's ayah list and scrolls it to the ayah named by
/// [ayahFocusRequestProvider] once that ayah's surah is shown.
///
/// The list builds lazily and ayahs differ in height, so the scope jumps to
/// an estimate from the ayahs that are built (their average height), repeats
/// until the target is built, then settles it into view.
class AyahJumpScope extends ConsumerStatefulWidget {
  const AyahJumpScope({
    super.key,
    required this.ayahs,
    required this.controller,
    required this.child,
  });

  final List<Ayah> ayahs;
  final ScrollController controller;
  final Widget child;

  @override
  ConsumerState<AyahJumpScope> createState() => _AyahJumpScopeState();
}

class _AyahJumpScopeState extends ConsumerState<AyahJumpScope> {
  final _built = <int, BuildContext>{}; // ayah number → its built target
  int? _handled;

  @override
  void initState() {
    super.initState();
    _maybeJump();
  }

  @override
  void didUpdateWidget(AyahJumpScope old) {
    super.didUpdateWidget(old);
    if (!identical(old.ayahs, widget.ayahs)) _maybeJump();
  }

  void _maybeJump() {
    final req = ref.read(ayahFocusRequestProvider);
    final ayahs = widget.ayahs;
    if (req == null || req.serial == _handled || ayahs.isEmpty) return;
    if (ayahs.first.surahNumber != req.surahNumber) return;
    final index = ayahs.indexWhere((a) => a.ayahNumber == req.ayahNumber);
    if (index < 0) return;
    _handled = req.serial;
    WidgetsBinding.instance.addPostFrameCallback((_) => _jump(index));
  }

  Future<void> _jump(int index) async {
    final ayahNumber = widget.ayahs[index].ayahNumber;
    for (var attempt = 0; attempt < 24; attempt++) {
      final c = widget.controller;
      if (!mounted || !c.hasClients) return;
      final target = _built[ayahNumber];
      if (target != null && target.mounted) {
        await Scrollable.ensureVisible(
          target,
          alignment: 0.2,
          duration: SakinaShape.settle,
          curve: SakinaShape.ease,
        );
        return;
      }
      final pos = c.position;
      c.jumpTo(_estimate(index, pos).clamp(0.0, pos.maxScrollExtent));
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  /// Scroll offset at which ayah [index] should start.
  double _estimate(int index, ScrollPosition pos) {
    final ayahs = widget.ayahs;
    final built = [
      for (final e in _built.entries)
        if (e.value.mounted && e.value.findRenderObject() is RenderBox)
          (number: e.key, box: e.value.findRenderObject()! as RenderBox),
    ];
    if (built.isEmpty) {
      return pos.maxScrollExtent * index / (ayahs.length - 1).clamp(1, 1 << 20);
    }
    built.sort(
      (a, b) => (a.number - ayahs[index].ayahNumber).abs().compareTo(
        (b.number - ayahs[index].ayahNumber).abs(),
      ),
    );
    final nearest = built.first;
    final nearestIndex = ayahs.indexWhere(
      (a) => a.ayahNumber == nearest.number,
    );
    final viewport = RenderAbstractViewport.of(nearest.box);
    final nearestOffset = viewport.getOffsetToReveal(nearest.box, 0).offset;
    final avg = built.fold(0.0, (s, b) => s + b.box.size.height) / built.length;
    const separator = 32.0; // the reader's divider height
    return nearestOffset + (index - nearestIndex) * (avg + separator);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(ayahFocusRequestProvider, (_, __) => _maybeJump());
    return _JumpRegistry(built: _built, child: widget.child);
  }
}

class _JumpRegistry extends InheritedWidget {
  const _JumpRegistry({required this.built, required super.child});

  final Map<int, BuildContext> built;

  @override
  bool updateShouldNotify(_JumpRegistry old) => !identical(old.built, built);
}

/// One ayah in the reader: registers itself with the [AyahJumpScope] and,
/// when it is the requested ayah, is marked with a soft panel and a brass
/// edge that fade out after a few seconds. Layout is unchanged either way.
class AyahJumpTarget extends ConsumerStatefulWidget {
  const AyahJumpTarget({super.key, required this.ayah, required this.child});

  final Ayah ayah;
  final Widget child;

  /// How long the highlight stays before fading.
  static const hold = Duration(milliseconds: 2400);

  @override
  ConsumerState<AyahJumpTarget> createState() => _AyahJumpTargetState();
}

class _AyahJumpTargetState extends ConsumerState<AyahJumpTarget> {
  Map<int, BuildContext>? _registry;
  int? _shownSerial;
  bool _lit = false;
  Timer? _fade;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registry = context
        .dependOnInheritedWidgetOfExactType<_JumpRegistry>()
        ?.built;
    _registry?[widget.ayah.ayahNumber] = context;
  }

  @override
  void dispose() {
    _fade?.cancel();
    if (identical(_registry?[widget.ayah.ayahNumber], context)) {
      _registry?.remove(widget.ayah.ayahNumber);
    }
    super.dispose();
  }

  void _light(int serial) {
    _shownSerial = serial;
    _lit = true;
    _fade?.cancel();
    _fade = Timer(AyahJumpTarget.hold, () {
      if (mounted) setState(() => _lit = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final req = ref.watch(ayahFocusRequestProvider);
    final a = widget.ayah;
    if (req != null &&
        req.isFor(a.surahNumber, a.ayahNumber) &&
        req.serial != _shownSerial) {
      _light(req.serial);
    }
    final sk = context.sk;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -16,
          right: -16,
          top: -10,
          bottom: -10,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _lit ? 1 : 0,
              duration: _lit ? SakinaShape.fade : const Duration(seconds: 1),
              curve: SakinaShape.ease,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: sk.raised,
                  border: Border(left: BorderSide(color: sk.brass, width: 4)),
                ),
              ),
            ),
          ),
        ),
        // The ayah's Arabic also glows while it is marked.
        SakinaGlowScope(lit: _lit, child: widget.child),
      ],
    );
  }
}
