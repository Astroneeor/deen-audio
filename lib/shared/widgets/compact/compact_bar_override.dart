import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What a screen wants in the compact top bar in place of the default (the
/// tab's name, a back button for places under More, and search).
@immutable
class CompactBarSpec {
  const CompactBarSpec({
    required this.title,
    this.titleWidget,
    this.onBack,
    this.actions = const [],
    this.search = true,
    this.id,
  });

  final String title;

  /// See `CompactTopBar.titleWidget`.
  final Widget? titleWidget;

  /// A back button that calls this; null keeps the default (back to More
  /// for the places listed there, none otherwise).
  final VoidCallback? onBack;

  /// Shown before the search button.
  final List<Widget> actions;

  /// Whether the search button stays.
  final bool search;

  /// What this bar depends on (the open playlist's name, say). A screen
  /// that builds its spec anew on every build gives one: the bar is then
  /// set again only when the id changes. Null: only when the spec is
  /// another object.
  final Object? id;

  /// Whether [other] is this same bar.
  bool same(CompactBarSpec? other) =>
      identical(this, other) || (id != null && id == other?.id);
}

/// Provides the top bar a screen has asked for, by tab route (an
/// `AppRoutes` path); null means the default bar. Set through
/// [CompactTopBarOverride].
final compactBarOverrideProvider =
    StateProvider.family<CompactBarSpec?, String>((ref, route) => null);

/// While it is in the tree, the compact top bar of the tab at [route] shows
/// [spec]. A screen wraps the part that needs it (an open surah, a hadith
/// being read):
///
/// ```dart
/// CompactTopBarOverride(
///   route: AppRoutes.quran,
///   spec: CompactBarSpec(title: surah.englishName, onBack: closeReader),
///   child: reader,
/// )
/// ```
///
/// It changes nothing in the desktop layout, which has no top bar.
class CompactTopBarOverride extends ConsumerStatefulWidget {
  const CompactTopBarOverride({
    super.key,
    required this.route,
    required this.spec,
    required this.child,
  });

  final String route;
  final CompactBarSpec spec;
  final Widget child;

  @override
  ConsumerState<CompactTopBarOverride> createState() => _OverrideState();
}

class _OverrideState extends ConsumerState<CompactTopBarOverride> {
  late StateController<CompactBarSpec?> _slot;

  @override
  void initState() {
    super.initState();
    _slot = ref.read(compactBarOverrideProvider(widget.route).notifier);
    _set(_slot, widget.spec);
  }

  @override
  void didUpdateWidget(CompactTopBarOverride old) {
    super.didUpdateWidget(old);
    if (old.route != widget.route) {
      _clear(_slot, old.spec);
      _slot = ref.read(compactBarOverrideProvider(widget.route).notifier);
    }
    if (old.route != widget.route || !old.spec.same(widget.spec)) {
      _set(_slot, widget.spec);
    }
  }

  @override
  void dispose() {
    _clear(_slot, widget.spec);
    super.dispose();
  }

  // Providers cannot change while the tree is building: after this frame.
  static void _set(StateController<CompactBarSpec?> slot, CompactBarSpec s) {
    Future.microtask(() {
      if (slot.mounted) slot.state = s;
    });
  }

  /// Clears the slot unless another override has taken it since.
  static void _clear(StateController<CompactBarSpec?> slot, CompactBarSpec s) {
    Future.microtask(() {
      if (slot.mounted && s.same(slot.state)) slot.state = null;
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
