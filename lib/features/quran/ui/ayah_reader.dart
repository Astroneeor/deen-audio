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
import 'ayah_tile.dart';

/// Right panel: displays all ayahs for the selected surah.
///
/// Features:
/// - Arabic text (RTL, large, Amiri font)
/// - Optional English translation
/// - Bookmark toggle per ayah
/// - Saves last-read position on scroll
/// - While the surah is recited: the current ayah is marked and kept in
///   view (smooth scroll, paused for a moment after the user scrolls), and
///   tapping an ayah seeks to it
class AyahReader extends ConsumerStatefulWidget {
  const AyahReader({super.key});

  @override
  ConsumerState<AyahReader> createState() => _AyahReaderState();
}

class _AyahReaderState extends ConsumerState<AyahReader> {
  final _controller = ScrollController();

  // Scrolling reports a position every frame; persist it at most twice a
  // second so the disk is not flooded and writes cannot land out of order.
  static const _saveInterval = Duration(milliseconds: 500);
  Timer? _saveTimer;
  Ayah? _unsaved;
  QuranRepository? _repo;
  int? _selectedSurah; // mirrors the provider; ref is unusable in dispose()

  // Following the recitation.
  static const _followScroll = Duration(milliseconds: 260);
  static const _userScrollGrace = Duration(seconds: 4);
  final Map<int, GlobalKey> _ayahKeys = {};
  DateTime? _userScrolledAt;

  void _onAyahVisible(Ayah ayah) {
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

  GlobalKey _keyFor(int ayah) => _ayahKeys.putIfAbsent(ayah, GlobalKey.new);

  void _onUserScroll() => _userScrolledAt = DateTime.now();

  /// Brings [ayah] into view, unless the user has just scrolled themselves.
  void _follow(int ayah, List<Ayah> ayahs) {
    final at = _userScrolledAt;
    if (at != null && DateTime.now().difference(at) < _userScrollGrace) return;
    final target = _ayahKeys[ayah]?.currentContext;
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
    if (index < 0 || !_controller.hasClients) return;
    final pos = _controller.position;
    final estimate = pos.maxScrollExtent * index / (ayahs.length - 1);
    _controller
        .animateTo(estimate, duration: _followScroll, curve: SakinaShape.ease)
        .then((_) {
          final built = _ayahKeys[ayah]?.currentContext;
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
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ayahsAsync = ref.watch(currentAyahsProvider);
    final selectedNumber = ref.watch(selectedSurahNumberProvider);
    if (_selectedSurah != selectedNumber) _ayahKeys.clear();
    _selectedSurah = selectedNumber;
    final showTranslation = ref.watch(showTranslationProvider);
    final fontSize = ref.watch(quranFontSizeProvider);

    ref.listen<int?>(recitingAyahProvider, (prev, next) {
      final ayahs = ref.read(currentAyahsProvider).valueOrNull;
      if (next == null || next == prev || ayahs == null) return;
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
            data: (ayahs) => ayahs.isEmpty
                ? const EmptyAyahsView()
                : AyahList(
                    ayahs: ayahs,
                    showTranslation: showTranslation,
                    fontSize: fontSize,
                    controller: _controller,
                    keyFor: _keyFor,
                    onAyahVisible: _onAyahVisible,
                    onUserScroll: _onUserScroll,
                    onSeek: _seekTo,
                  ),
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
