import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Global playback actions reachable from the keyboard.
enum PlaybackShortcut {
  togglePlay, // Space
  seekForward, // →
  seekBackward, // ←
  next, // N, Shift+→
  previous, // P, Shift+←
  volumeUp, // ↑
  volumeDown, // ↓
  toggleMute, // M
  toggleShuffle, // S
  cycleRepeat, // R
  speedUp, // Shift+. (>)
  speedDown, // Shift+, (<)
  showHelp, // ?
}

/// The shortcuts as shown in the cheat sheet: keys, then what they do.
const playbackShortcutHelp = <(String, String)>[
  ('Space', 'Play / pause'),
  ('Left / Right', 'Seek 10 seconds back / forward'),
  ('P or Shift+Left', 'Previous track'),
  ('N or Shift+Right', 'Next track'),
  ('Up / Down', 'Volume up / down'),
  ('M', 'Mute / unmute'),
  ('S', 'Shuffle on / off'),
  ('R', 'Repeat: off, all, one'),
  ('Shift+. / Shift+,', 'Faster / slower (0.05×)'),
  ('Ctrl+F or Ctrl+K', 'Search the Quran'),
  ('?', 'Show these shortcuts'),
];

/// Shortcuts a held key repeats; the rest fire once per press.
const _repeating = {
  PlaybackShortcut.seekForward,
  PlaybackShortcut.seekBackward,
  PlaybackShortcut.volumeUp,
  PlaybackShortcut.volumeDown,
  PlaybackShortcut.speedUp,
  PlaybackShortcut.speedDown,
};

/// The shortcut for [event], given whether Shift is held; null for other
/// keys. Shifted punctuation can arrive as either key (`.` or `>`),
/// depending on the platform and layout, so both are accepted.
PlaybackShortcut? playbackShortcutFor(KeyEvent event, {required bool shift}) {
  final k = event.logicalKey;
  final ch = event.character;
  if (k == LogicalKeyboardKey.question || ch == '?') {
    return PlaybackShortcut.showHelp;
  }
  if (k == LogicalKeyboardKey.greater || ch == '>') {
    return PlaybackShortcut.speedUp;
  }
  if (k == LogicalKeyboardKey.less || ch == '<') {
    return PlaybackShortcut.speedDown;
  }
  if (shift) {
    if (k == LogicalKeyboardKey.slash) return PlaybackShortcut.showHelp;
    if (k == LogicalKeyboardKey.period) return PlaybackShortcut.speedUp;
    if (k == LogicalKeyboardKey.comma) return PlaybackShortcut.speedDown;
    if (k == LogicalKeyboardKey.arrowLeft) return PlaybackShortcut.previous;
    if (k == LogicalKeyboardKey.arrowRight) return PlaybackShortcut.next;
  }
  return _plainKeys[k];
}

final _plainKeys = <LogicalKeyboardKey, PlaybackShortcut>{
  LogicalKeyboardKey.space: PlaybackShortcut.togglePlay,
  LogicalKeyboardKey.arrowRight: PlaybackShortcut.seekForward,
  LogicalKeyboardKey.arrowLeft: PlaybackShortcut.seekBackward,
  LogicalKeyboardKey.arrowUp: PlaybackShortcut.volumeUp,
  LogicalKeyboardKey.arrowDown: PlaybackShortcut.volumeDown,
  LogicalKeyboardKey.keyN: PlaybackShortcut.next,
  LogicalKeyboardKey.keyP: PlaybackShortcut.previous,
  LogicalKeyboardKey.keyM: PlaybackShortcut.toggleMute,
  LogicalKeyboardKey.keyS: PlaybackShortcut.toggleShuffle,
  LogicalKeyboardKey.keyR: PlaybackShortcut.cycleRepeat,
};

/// Listens for the app-wide playback keys around [child] and reports them
/// through [onShortcut].
///
/// A key is left alone (and keeps its normal meaning) when:
/// * it is combined with Ctrl / Alt / Meta;
/// * the user is typing in a text field;
/// * a dialog, bottom sheet or popup menu is open;
/// * a focused control inside [child] consumes it first (e.g. a slider
///   handling the arrow keys).
///
/// Otherwise the key is consumed, so it cannot *also* activate whichever
/// button happens to hold keyboard focus or move focus around. Holding a key
/// repeats seeking, volume and speed only.
class PlaybackShortcutScope extends StatefulWidget {
  final ValueChanged<PlaybackShortcut> onShortcut;
  final Widget child;

  const PlaybackShortcutScope({
    super.key,
    required this.onShortcut,
    required this.child,
  });

  @override
  State<PlaybackShortcutScope> createState() => _PlaybackShortcutScopeState();
}

class _PlaybackShortcutScopeState extends State<PlaybackShortcutScope> {
  /// Never takes focus itself; it only sees keys bubbling up from [child].
  final _node = FocusNode(
    debugLabel: 'PlaybackShortcutScope',
    canRequestFocus: false,
    skipTraversal: true,
  );

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onGlobalKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onGlobalKey);
    _node.dispose();
    super.dispose();
  }

  /// Covers the case where keyboard focus is outside [child] (nothing
  /// focused yet, or focus resting on the window's root scope). When focus is
  /// inside [child], [_onFocusKey] handles the event instead, after the
  /// focused control has had its chance.
  bool _onGlobalKey(KeyEvent event) {
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && primary.ancestors.contains(_node)) return false;
    return _handle(event) == KeyEventResult.handled;
  }

  KeyEventResult _onFocusKey(FocusNode node, KeyEvent event) => _handle(event);

  KeyEventResult _handle(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    final shortcut = playbackShortcutFor(event, shift: keyboard.isShiftPressed);
    if (shortcut == null) return KeyEventResult.ignored;

    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }

    final focusContext = FocusManager.instance.primaryFocus?.context;
    if (focusContext != null &&
        focusContext.mounted &&
        (_isTextInput(focusContext) || _isInsidePopup(focusContext))) {
      return KeyEventResult.ignored;
    }

    if (event is KeyDownEvent || _repeating.contains(shortcut)) {
      widget.onShortcut(shortcut);
    }
    return KeyEventResult.handled;
  }

  /// A focused text field's focus node is attached to the `Focus` widget
  /// that [EditableText] builds, so the EditableText is an *ancestor* of the
  /// focus context rather than the context's own widget.
  static bool _isTextInput(BuildContext focusContext) =>
      focusContext.widget is EditableText ||
      focusContext.findAncestorWidgetOfExactType<EditableText>() != null;

  /// Opening a dialog / sheet / menu moves keyboard focus into its route, so
  /// the route enclosing the focused widget tells us whether one is open.
  static bool _isInsidePopup(BuildContext focusContext) =>
      ModalRoute.of(focusContext) is PopupRoute;

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _node,
      onKeyEvent: _onFocusKey,
      child: widget.child,
    );
  }
}
