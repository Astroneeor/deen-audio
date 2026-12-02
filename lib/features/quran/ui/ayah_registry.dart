import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../reading/data/visible_ayahs.dart';

/// The one record of which ayahs the reader has built, and where. Each
/// ayah in the list registers its context here (see `AyahJumpTarget`).
///
/// Three things read it, so they agree on what is on screen:
/// - [measure]: the ayahs on view (last-read position, reading tracking),
/// - follow-along: [contextOf] the recited ayah, to keep it in view,
/// - search jumps: [contextOf] the target and [built] to estimate offsets.
class AyahRegistry {
  final _built = <int, ({int surah, BuildContext context})>{};

  /// Records [context] as ayah [ayah] of [surah].
  void register(int surah, int ayah, BuildContext context) =>
      _built[ayah] = (surah: surah, context: context);

  /// Forgets [context] if it is still the one recorded for [ayah].
  void unregister(int ayah, BuildContext context) {
    if (identical(_built[ayah]?.context, context)) _built.remove(ayah);
  }

  /// The built, mounted context of [ayah] in [surah], or null.
  BuildContext? contextOf(int surah, int ayah) {
    final e = _built[ayah];
    return e != null && e.surah == surah && e.context.mounted
        ? e.context
        : null;
  }

  /// Laid-out ayahs of [surah] with their render boxes.
  Iterable<({int ayah, RenderBox box})> built(int surah) sync* {
    for (final MapEntry(key: ayah, value: e) in _built.entries) {
      if (e.surah != surah || !e.context.mounted) continue;
      final box = e.context.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize) {
        yield (ayah: ayah, box: box);
      }
    }
  }

  /// The ayahs of [surah] on view in the scrollable at [position], from
  /// their laid-out boxes; null if none are laid out.
  VisibleAyahs? measure(int surah, ScrollPosition position) {
    final extents = <AyahExtent>[];
    for (final b in built(surah)) {
      final viewport = RenderAbstractViewport.maybeOf(b.box);
      if (viewport == null) continue;
      final top = viewport.getOffsetToReveal(b.box, 0).offset;
      extents.add((ayah: b.ayah, top: top, bottom: top + b.box.size.height));
    }
    final r = visibleAyahRange(
      extents,
      pixels: position.pixels,
      viewport: position.viewportDimension,
    );
    return r == null ? null : VisibleAyahs(surah, r.first, r.last);
  }
}
