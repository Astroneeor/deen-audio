import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/ayah_search_hit.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/text/arabic_search_text.dart';
import '../../../../core/theme/sakina_tokens.dart';
import '../../../hadith/ui/hadith_search_section.dart';
import '../../../../core/models/hadith.dart';
import '../../providers/quran_search_providers.dart';
import 'search_result_tile.dart';
import 'search_states.dart';

/// The search box: a field, results as you type, and key hints.
///
/// ↑/↓ move the selection, Enter opens it (as does a click); Esc is handled
/// by the dialog route around the panel. [onOpen] receives the chosen hit.
class QuranSearchPanel extends ConsumerStatefulWidget {
  const QuranSearchPanel({
    super.key,
    required this.onOpen,
    this.onOpenHadith,
    this.fill = false,
  });

  final ValueChanged<AyahSearchHit> onOpen;

  /// When set, matching hadith are listed in a second section.
  final ValueChanged<HadithSummary>? onOpenHadith;

  /// Fill the space given (the full-screen search of the compact layout)
  /// rather than be as tall as the results, and leave out the key hints.
  final bool fill;

  @override
  ConsumerState<QuranSearchPanel> createState() => _QuranSearchPanelState();
}

class _QuranSearchPanelState extends ConsumerState<QuranSearchPanel> {
  late final TextEditingController _field;
  final _scroll = ScrollController();
  final _keys = <int, GlobalKey>{};
  var _selected = 0;

  @override
  void initState() {
    super.initState();
    final text = ref.read(quranSearchTextProvider);
    // Reopening keeps the last search, selected so typing replaces it.
    _field = TextEditingController(text: text)
      ..selection = TextSelection(baseOffset: 0, extentOffset: text.length);
  }

  @override
  void dispose() {
    _field.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _setText(String text) {
    ref.read(quranSearchTextProvider.notifier).state = text;
    setState(() => _selected = 0);
  }

  void _useExample(String word) {
    _field.value = TextEditingValue(
      text: word,
      selection: TextSelection.collapsed(offset: word.length),
    );
    _setText(word);
  }

  List<AyahSearchHit> get _hits =>
      ref.read(quranSearchResultsProvider).valueOrNull?.hits ?? const [];

  void _move(int delta) {
    final hits = _hits;
    if (hits.isEmpty) return;
    setState(() => _selected = (_selected + delta).clamp(0, hits.length - 1));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keys[_selected]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: SakinaShape.fade,
          curve: SakinaShape.ease,
          alignmentPolicy: delta > 0
              ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
              : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        );
      }
    });
  }

  void _openSelected() {
    final hits = _hits;
    if (_selected < hits.length) widget.onOpen(hits[_selected]);
  }

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final text = ref.watch(quranSearchTextProvider);
    final query = ref.watch(quranSearchQueryProvider);
    final results = ref.watch(quranSearchResultsProvider).valueOrNull;
    final hits = query.isEmpty ? const <AyahSearchHit>[] : results?.hits;

    final Widget body;
    if (query.isEmpty) {
      body = SearchHint(onExample: _useExample);
    } else if (hits == null) {
      body = const SizedBox(height: 120); // first search still running
    } else if (hits.isEmpty) {
      body = SearchNoResults(text: text);
    } else {
      body = ListView.builder(
        controller: _scroll,
        shrinkWrap: !widget.fill,
        padding: const EdgeInsets.symmetric(vertical: SakinaShape.space1),
        itemCount: hits.length,
        itemBuilder: (_, i) => SearchResultTile(
          key: _keys.putIfAbsent(i, GlobalKey.new),
          hit: hits[i],
          query: query,
          selected: i == _selected,
          onTap: () => widget.onOpen(hits[i]),
          onHover: () => setState(() => _selected = i),
        ),
      );
    }

    final count = hits == null || hits.isEmpty
        ? null
        : '${hits.length}${results!.hasMore ? '+' : ''} '
              '${hits.length == 1 ? 'ayah' : 'ayahs'}';

    final fill = widget.fill;
    final keyHints =
        !fill &&
        ref.watch(
          platformCapabilitiesProvider.select((c) => c.hasKeyboardShortcuts),
        );
    return Material(
      color: sk.surface,
      shape: fill
          ? null
          : RoundedRectangleBorder(
              borderRadius: SakinaShape.radius,
              side: BorderSide(color: sk.rule),
            ),
      clipBehavior: fill ? Clip.none : Clip.antiAlias,
      child: Column(
        mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                  _move(1),
              const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                  _move(-1),
              const SingleActivator(LogicalKeyboardKey.enter): _openSelected,
              const SingleActivator(LogicalKeyboardKey.numpadEnter):
                  _openSelected,
            },
            child: _SearchField(controller: _field, onChanged: _setText),
          ),
          Divider(height: 1, color: sk.rule),
          fill
              ? Expanded(
                  child: Align(alignment: Alignment.topCenter, child: body),
                )
              : Flexible(child: body),
          if (widget.onOpenHadith case final openHadith?)
            HadithSearchSection(onOpen: openHadith),
          // Full screen, the footer is the result count alone.
          if (!fill || count != null) ...[
            Divider(height: 1, color: sk.rule),
            SearchFooter(count: count, keyHints: keyHints),
          ],
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) {
        final arabic = containsArabic(value.text);
        return TextField(
          controller: controller,
          autofocus: true,
          onChanged: onChanged,
          cursorColor: sk.accentText,
          textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
          style: arabic
              ? context.arabicText(SakinaType.lg, color: sk.text)
              : TextStyle(fontSize: SakinaType.md + 1, color: sk.text),
          decoration: InputDecoration(
            hintText: 'Search the Quran in English or Arabic',
            hintStyle: TextStyle(color: sk.textMuted, fontSize: SakinaType.md),
            prefixIcon: Icon(Icons.search, size: 20, color: sk.brassText),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
          ),
        );
      },
    );
  }
}
