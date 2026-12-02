import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/ayah.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../features/settings/providers/settings_providers.dart';
import '../../recitation/providers/recitation_controller.dart';
import '../../recitation/providers/recitation_providers.dart';
import '../../recitation/ui/recitation_notice_strip.dart';
import '../data/quran_repository.dart';
import '../providers/quran_providers.dart';
import 'ayah_list.dart';
import 'ayah_reader_header.dart';
import 'ayah_registry.dart';
import 'ayah_tile.dart';

/// Right panel: displays all ayahs for the selected surah.
///
/// - Arabic text (RTL, large, Amiri font), optional translation, bookmarks
/// - Each surah gets its own list and scroll controller, so a new surah
///   opens at its top (or at the ayah a jump / restore asks for)
/// - What is on screen is measured from the laid-out ayahs (one shared
///   [AyahRegistry]) and published as [visibleAyahsProvider]; the first ayah
///   on screen is saved as the last-read position once the user has moved
/// - While the surah is recited: the current ayah is marked and kept in
///   view (paused for a moment after the user scrolls); a tap seeks to it
/// - Switching surah keeps the old list up until the new ayahs are loaded
///   (no loading flash)
class AyahReader extends ConsumerStatefulWidget {
  const AyahReader({super.key});

  @override
  ConsumerState<AyahReader> createState() => _AyahReaderState();
}

class _AyahReaderState extends ConsumerState<AyahReader> {
  final _registry = AyahRegistry();
  ScrollController? _controller;
  int? _listSurah; // the surah [_controller] belongs to

  // Scrolling reports a position every frame; persist it at most twice a
  // second so the disk is not flooded and writes cannot land out of order.
  static const _saveInterval = Duration(milliseconds: 500);
  Timer? _saveTimer;
  Ayah? _unsaved;
  QuranRepository? _repo;
  int? _selectedSurah; // mirrors the provider; ref is unusable in dispose()
  bool _moved = false; // the list was scrolled (by the user, a jump, follow)
  bool _measureQueued = false;

  // Following the recitation.
  static const _followScroll = Duration(milliseconds: 260);
  static const _userScrollGrace = Duration(seconds: 4);
  DateTime? _userScrolledAt;

  ScrollController _controllerFor(int surah) {
    if (_listSurah == surah && _controller != null) return _controller!;
    final old = _controller;
    // The old list detaches during this frame; dispose its controller after.
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    _listSurah = surah;
    _moved = false;
    return _controller = ScrollController(keepScrollOffset: false);
  }

  void _scheduleMeasure() {
    if (_measureQueued) return;
    _measureQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureQueued = false;
      _measure();
    });
  }

  void _measure() {
    final c = _controller;
    if (!mounted || c == null || !c.hasClients) return;
    final surah = ref.read(selectedSurahNumberProvider);
    if (_listSurah != surah) return; // still showing the previous surah
    final pos = c.position;
    final v = _registry.measure(surah, pos);
    if (v == null) return;
    final visible = ref.read(visibleAyahsProvider.notifier);
    if (visible.state != v) visible.state = v;
    if (pos.pixels > 0) _moved = true;
    if (_moved)
      _saveLater(
        Ayah()
          ..surahNumber = surah
          ..ayahNumber = v.first,
      );
  }

  void _saveLater(Ayah ayah) {
    _repo = ref.read(quranRepositoryProvider);
    _unsaved = ayah;
    _saveTimer ??= Timer(_saveInterval, _saveNow);
  }

  void _saveNow() {
    _saveTimer?.cancel();
    _saveTimer = null;
    final ayah = _unsaved;
    _unsaved = null;
    if (ayah == null) return;
    // A position from a surah the user has since left is stale.
    if (ayah.surahNumber != _selectedSurah) return;
    _repo?.saveLastRead(ayah.surahNumber, ayah.ayahNumber);
  }

  void _onUserScroll() {
    _userScrolledAt = DateTime.now();
    _moved = true;
  }

  /// Brings [ayah] into view, unless the user has just scrolled themselves.
  void _follow(int ayah, List<Ayah> ayahs) {
    final at = _userScrolledAt;
    if (at != null && DateTime.now().difference(at) < _userScrollGrace) return;
    final surah = ayahs.first.surahNumber;
    final target = _registry.contextOf(surah, ayah);
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        alignment: 0.2,
        duration: _followScroll,
        curve: SakinaShape.ease,
      );
      return;
    }
    // Not built yet (far off screen): glide to its estimated place, then
    // settle on it once it has been laid out.
    final index = ayahs.indexWhere((a) => a.ayahNumber == ayah);
    final c = _controller;
    if (index < 0 || c == null || !c.hasClients) return;
    final estimate = c.position.maxScrollExtent * index / (ayahs.length - 1);
    c
        .animateTo(estimate, duration: _followScroll, curve: SakinaShape.ease)
        .then((_) {
          final built = _registry.contextOf(surah, ayah);
          if (built != null && mounted) {
            Scrollable.ensureVisible(built, alignment: 0.2);
          }
        });
  }

  void _seekTo(int ayah) {
    _userScrolledAt = null; // the user chose this ayah: follow it again
    ref.read(recitationControllerProvider).seekToAyah(ayah);
  }

  @override
  void dispose() {
    _saveNow(); // do not lose the last position when leaving the screen
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ayahsAsync = ref.watch(currentAyahsProvider);
    _selectedSurah = ref.watch(selectedSurahNumberProvider);
    final showTranslation = ref.watch(showTranslationProvider);
    final fontSize = ref.watch(quranFontSizeProvider);

    ref.listen<int?>(recitingAyahProvider, (prev, next) {
      final ayahs = ref.read(currentAyahsProvider).valueOrNull;
      if (next == null || next == prev || ayahs == null || ayahs.isEmpty) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _follow(next, ayahs);
      });
    });

    return Column(
      children: [
        const AyahReaderHeader(),
        Divider(height: 1, color: context.sk.rule),
        const RecitationNoticeStrip(),
        Expanded(
          child: ayahsAsync.when(
            skipLoadingOnReload: true,
            data: (ayahs) {
              if (ayahs.isEmpty) return const EmptyAyahsView();
              final surah = ayahs.first.surahNumber;
              _scheduleMeasure(); // also after a rebuild (font size, …)
              return AyahList(
                key: ValueKey(surah),
                ayahs: ayahs,
                showTranslation: showTranslation,
                fontSize: fontSize,
                controller: _controllerFor(surah),
                registry: _registry,
                onScrolled: _scheduleMeasure,
                onUserScroll: _onUserScroll,
                onSeek: _seekTo,
              );
            },
            loading: () => const AyahListSkeleton(),
            error: (e, _) => Center(
              child: Text(
                'Error: $e',
                style: TextStyle(color: context.sk.alertText),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
