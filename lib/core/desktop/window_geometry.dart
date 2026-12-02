import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

/// One connected screen: a stable [key] and the area windows may use
/// (excluding panels / taskbar), in global logical pixels.
class ScreenArea {
  const ScreenArea({
    required this.key,
    required this.visible,
    this.primary = false,
  });

  final String key;
  final Rect visible;
  final bool primary;

  @override
  String toString() => 'ScreenArea($key, $visible, primary: $primary)';
}

/// The window's normal (not maximised) bounds and whether it was maximised.
class SavedWindow {
  const SavedWindow(this.bounds, {this.maximized = false});

  final Rect bounds;
  final bool maximized;

  Map<String, Object> toJson() => {
    'x': bounds.left,
    'y': bounds.top,
    'w': bounds.width,
    'h': bounds.height,
    'maximized': maximized,
  };

  static SavedWindow? fromJson(Object? m) {
    if (m is! Map) return null;
    final x = m['x'], y = m['y'], w = m['w'], h = m['h'];
    if (x is! num || y is! num || w is! num || h is! num) return null;
    if (w <= 0 || h <= 0) return null;
    final r = Rect.fromLTWH(
      x.toDouble(),
      y.toDouble(),
      w.toDouble(),
      h.toDouble(),
    );
    if (!r.isFinite) return null;
    return SavedWindow(r, maximized: m['maximized'] == true);
  }
}

/// Window placement remembered per display, plus which display was last used.
/// Device-local (never synced): screens differ between machines.
class WindowLayoutMemory {
  const WindowLayoutMemory({this.lastDisplay, this.displays = const {}});

  final String? lastDisplay;
  final Map<String, SavedWindow> displays;

  /// Records [window] for [displayKey] and makes it the last-used display.
  WindowLayoutMemory remember(String displayKey, SavedWindow window) =>
      WindowLayoutMemory(
        lastDisplay: displayKey,
        displays: {...displays, displayKey: window},
      );

  String toJson() => jsonEncode({
    'lastDisplay': lastDisplay,
    'displays': {for (final e in displays.entries) e.key: e.value.toJson()},
  });

  /// Tolerant of damaged values: anything unreadable is dropped.
  factory WindowLayoutMemory.fromJson(String? json) {
    if (json == null) return const WindowLayoutMemory();
    try {
      final m = jsonDecode(json);
      if (m is! Map) return const WindowLayoutMemory();
      final raw = m['displays'];
      final displays = <String, SavedWindow>{};
      if (raw is Map) {
        for (final e in raw.entries) {
          final w = SavedWindow.fromJson(e.value);
          if (e.key is String && w != null) displays[e.key as String] = w;
        }
      }
      final last = m['lastDisplay'];
      return WindowLayoutMemory(
        lastDisplay: last is String ? last : null,
        displays: displays,
      );
    } on FormatException {
      return const WindowLayoutMemory();
    }
  }
}

/// Default window size when nothing has been saved yet.
const defaultWindowSize = Size(1280, 800);

/// Where the window should open: [memory] fitted to the [screens] that are
/// connected now. Prefers the last-used display, then any connected display
/// with a saved placement (primary first); otherwise the last saved size,
/// centred on the primary screen. Always kept inside one screen's visible
/// area and no smaller than [minimumSize] (unless the screen is smaller).
SavedWindow resolveStartupWindow(
  WindowLayoutMemory memory,
  List<ScreenArea> screens, {
  required Size minimumSize,
}) {
  final last = memory.displays[memory.lastDisplay];
  if (screens.isEmpty) {
    if (last == null) return SavedWindow(Offset.zero & defaultWindowSize);
    return SavedWindow(
      _atLeast(last.bounds, minimumSize),
      maximized: last.maximized,
    );
  }

  final ordered = [
    ...screens.where((s) => s.primary),
    ...screens.where((s) => !s.primary),
  ];
  final candidates = [
    if (memory.lastDisplay != null) memory.lastDisplay!,
    for (final s in ordered) s.key,
  ];
  for (final key in candidates) {
    final saved = memory.displays[key];
    final screen = _screenWithKey(key, saved, screens);
    if (saved != null && screen != null) {
      return SavedWindow(
        _fit(saved.bounds, screen.visible, minimumSize),
        maximized: saved.maximized,
      );
    }
  }

  final primary = ordered.first;
  final size = last?.bounds.size ?? defaultWindowSize;
  final centred = Rect.fromCenter(
    center: primary.visible.center,
    width: size.width,
    height: size.height,
  );
  return SavedWindow(
    _fit(centred, primary.visible, minimumSize),
    maximized: last?.maximized ?? false,
  );
}

/// The screen that holds most of [window] (the primary screen if none does).
ScreenArea? screenFor(Rect window, List<ScreenArea> screens) {
  if (screens.isEmpty) return null;
  ScreenArea? best;
  var bestArea = 0.0;
  for (final s in screens) {
    final i = s.visible.intersect(window);
    final area = i.width > 0 && i.height > 0 ? i.width * i.height : 0.0;
    if (area > bestArea) {
      bestArea = area;
      best = s;
    }
  }
  return best ??
      screens.firstWhere((s) => s.primary, orElse: () => screens.first);
}

/// Of the screens with [key], the one holding the saved window (two identical
/// monitors share a key), else the first.
ScreenArea? _screenWithKey(
  String key,
  SavedWindow? saved,
  List<ScreenArea> screens,
) {
  final matching = screens.where((s) => s.key == key).toList();
  if (matching.isEmpty) return null;
  if (saved == null || matching.length == 1) return matching.first;
  return matching.firstWhere(
    (s) => s.visible.contains(saved.bounds.center),
    orElse: () => matching.first,
  );
}

Rect _atLeast(Rect r, Size min) => Rect.fromLTWH(
  r.left,
  r.top,
  math.max(r.width, min.width),
  math.max(r.height, min.height),
);

/// [r] resized to fit [area] (but at least [min]) and moved fully inside it.
Rect _fit(Rect r, Rect area, Size min) {
  final w = math.min(math.max(r.width, min.width), area.width);
  final h = math.min(math.max(r.height, min.height), area.height);
  final x = r.left.clamp(area.left, area.right - w).toDouble();
  final y = r.top.clamp(area.top, area.bottom - h).toDouble();
  return Rect.fromLTWH(x, y, w, h);
}
