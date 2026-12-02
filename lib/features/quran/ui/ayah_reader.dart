import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/ayah.dart';
import '../../../core/models/surah.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../features/settings/providers/settings_providers.dart';
import '../data/quran_repository.dart';
import '../providers/quran_providers.dart';
import 'ayah_jump.dart';
import 'ayah_tile.dart';

/// Right panel: displays all ayahs for the selected surah.
///
/// Features:
/// - Arabic text (RTL, large, Amiri font)
/// - Optional English translation
/// - Tap ayah → toggle bookmark
/// - Saves last-read position on scroll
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

  @override
  void dispose() {
    _saveNow(); // do not lose the last position when leaving the screen
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surahsAsync = ref.watch(surahsProvider);
    final ayahsAsync = ref.watch(currentAyahsProvider);
    final selectedNumber = ref.watch(selectedSurahNumberProvider);
    _selectedSurah = selectedNumber;
    final showTranslation = ref.watch(showTranslationProvider);
    final fontSize = ref.watch(quranFontSizeProvider);

    return Column(
      children: [
        // ── Header ──────────────────────────────────────────────────────────
        _Header(
          surahsAsync: surahsAsync,
          selectedNumber: selectedNumber,
          showTranslation: showTranslation,
        ),
        Divider(height: 1, color: context.sk.rule),

        // ── Ayah list ────────────────────────────────────────────────────────
        Expanded(
          child: ayahsAsync.when(
            data: (ayahs) => ayahs.isEmpty
                ? const EmptyAyahsView()
                : _AyahList(
                    ayahs: ayahs,
                    showTranslation: showTranslation,
                    fontSize: fontSize,
                    controller: _controller,
                    onAyahVisible: _onAyahVisible,
                  ),
            loading: () => Center(
              child: CircularProgressIndicator(
                color: context.sk.accentText,
                strokeWidth: 2,
              ),
            ),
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

// ── Header ─────────────────────────────────────────────────────────────────────

class _Header extends ConsumerWidget {
  final AsyncValue<List<Surah>> surahsAsync;
  final int selectedNumber;
  final bool showTranslation;

  const _Header({
    required this.surahsAsync,
    required this.selectedNumber,
    required this.showTranslation,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surah = surahsAsync.valueOrNull
        ?.where((s) => s.number == selectedNumber)
        .firstOrNull;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (surah != null) ...[
                  Text(
                    surah.name,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppFonts.quranText,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: context.sk.accentText,
                    ),
                  ),
                  Text(
                    '${surah.englishName} · ${surah.englishNameTranslation} · '
                    '${surah.numberOfAyahs} ayahs · ${surah.revelationType}',
                    style: TextStyle(fontSize: 12, color: context.sk.textMuted),
                  ),
                ] else
                  Text(
                    'Select a surah',
                    style: TextStyle(color: context.sk.textMuted, fontSize: 14),
                  ),
              ],
            ),
          ),
          // Translation toggle
          Tooltip(
            message: showTranslation ? 'Hide translation' : 'Show translation',
            child: IconButton(
              onPressed: () => ref
                  .read(showTranslationProvider.notifier)
                  .set(!showTranslation),
              icon: Icon(
                showTranslation ? Icons.translate : Icons.translate_outlined,
              ),
              color: showTranslation
                  ? context.sk.accentText
                  : context.sk.textMuted,
              iconSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Ayah list ─────────────────────────────────────────────────────────────────

class _AyahList extends ConsumerWidget {
  final List<Ayah> ayahs;
  final bool showTranslation;
  final double fontSize;
  final ScrollController controller;
  final void Function(Ayah) onAyahVisible;

  const _AyahList({
    required this.ayahs,
    required this.showTranslation,
    required this.fontSize,
    required this.controller,
    required this.onAyahVisible,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarkedAsync = ref.watch(bookmarkedAyahsProvider);
    final bookmarked = bookmarkedAsync.valueOrNull ?? {};

    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n is ScrollUpdateNotification && ayahs.isNotEmpty) {
          // Approximate visible ayah from scroll ratio
          final ratio =
              (controller.offset / (controller.position.maxScrollExtent + 1))
                  .clamp(0.0, 1.0);
          final idx = (ratio * (ayahs.length - 1)).round();
          onAyahVisible(ayahs[idx]);
        }
        return false;
      },
      // AyahJumpScope/Target: search scrolls to and highlights an ayah.
      child: AyahJumpScope(ayahs: ayahs, controller: controller, child:
          ListView.separated(
        controller: controller,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        itemCount: ayahs.length,
        separatorBuilder: (_, __) =>
            Divider(height: 32, color: context.sk.rule),
        itemBuilder: (_, i) {
          final ayah = ayahs[i];
          return AyahJumpTarget(ayah: ayah, child: AyahTile(
            ayah: ayah,
            showTranslation: showTranslation,
            fontSize: fontSize,
            isBookmarked: bookmarked.contains(ayah.ayahNumber),
            onBookmarkTap: () => ref
                .read(quranRepositoryProvider)
                .toggleBookmark(ayah.surahNumber, ayah.ayahNumber),
          ));
        },
      )),
    );
  }
}
