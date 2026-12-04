import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../quran/providers/quran_providers.dart';
import '../providers/recitation_controller.dart';
import '../providers/recitation_notice.dart';
import '../providers/recitation_providers.dart';

/// A calm one-line strip under the reader header saying how the open surah
/// plays (streamed, without follow-along) or why it cannot, with the one
/// thing to do about it. Never downloads anything by itself: it links to
/// Downloads, or fetches missing timings when the user presses the button.
class RecitationNoticeStrip extends ConsumerWidget {
  const RecitationNoticeStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(streamTimingsProvider);
    final notice = ref.watch(recitationNoticeProvider);
    return AnimatedSize(
      duration: SakinaShape.settle,
      curve: SakinaShape.ease,
      alignment: Alignment.topCenter,
      child: notice == null
          ? const SizedBox(width: double.infinity)
          : _Strip(notice: notice),
    );
  }
}

class _Strip extends ConsumerWidget {
  const _Strip({required this.notice});

  final RecitationNotice notice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rec = ref.watch(surahRecitationProvider).valueOrNull;
    final surahNumber = ref.watch(selectedSurahNumberProvider);
    final surah = ref
        .watch(surahsProvider)
        .valueOrNull
        ?.where((s) => s.number == surahNumber)
        .firstOrNull;
    final surahName = surah?.englishName ?? 'This surah';
    final reciter = rec?.reciter ?? '';
    void downloads() => context.go(AppRoutes.downloads);
    void fetch() =>
        ref.read(recitationControllerProvider).fetchMissingTimings();

    // Where audio cannot be kept (the web app) there is nothing in
    // Downloads to send the reader to: recitation is streamed or absent.
    final keeps = ref.watch(platformCapabilitiesProvider).canDownloadFiles;
    final (
      String text,
      String? action,
      VoidCallback? onAction,
    ) = switch (notice) {
      RecitationNotice.noReciter when !keeps => (
        'The list of reciters could not be loaded. Check the connection.',
        null,
        null,
      ),
      RecitationNotice.notDownloaded when !keeps => (
        '$surahName by $reciter is not available to stream.',
        null,
        null,
      ),
      RecitationNotice.streaming when !keeps => ('Streaming', null, null),
      RecitationNotice.noReciter => (
        'Download a reciter to listen while you read.',
        'Open Downloads',
        downloads,
      ),
      RecitationNotice.notDownloaded => (
        "$surahName by $reciter isn't downloaded yet.",
        'Open Downloads',
        downloads,
      ),
      RecitationNotice.streaming => (
        'Streaming · Download to keep offline',
        'Open Downloads',
        downloads,
      ),
      RecitationNotice.scannedOnly => (
        'Playing from your library. Ayah follow-along needs a '
            'recitation from Downloads.',
        'Open Downloads',
        downloads,
      ),
      RecitationNotice.timingsMissing => (
        'Ayah timings for this recitation are not on this computer yet.',
        'Get timings',
        fetch,
      ),
      RecitationNotice.fetchingTimings => ('Getting ayah timings…', null, null),
      RecitationNotice.olderRecording => (
        'This download is an older recording without ayah timings. '
            'Download it again to follow along.',
        'Open Downloads',
        downloads,
      ),
      RecitationNotice.timingsFailed => (
        "Couldn't get the ayah timings. Check the connection and try "
            'again.',
        'Try again',
        fetch,
      ),
      RecitationNotice.noTimings => (
        'This recitation plays without ayah follow-along.',
        null,
        null,
      ),
    };

    final compact = context.isCompact;
    final message = [
      Icon(Icons.info_outline, size: 16, color: context.sk.brassText),
      const SizedBox(width: SakinaShape.space3),
      Expanded(
        child: Text(
          text,
          style: TextStyle(fontSize: 13, color: context.sk.textMuted),
        ),
      ),
    ];
    final button = action == null
        ? null
        : TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: context.sk.accentText,
              shape: const RoundedRectangleBorder(
                borderRadius: SakinaShape.radius,
              ),
            ),
            child: Text(action),
          );
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.sk.surface,
        border: Border(bottom: BorderSide(color: context.sk.rule)),
      ),
      padding: compact
          ? const EdgeInsets.fromLTRB(16, 8, 8, 4)
          : const EdgeInsets.fromLTRB(24, 8, 16, 8),
      // On a phone the action sits under the text, which keeps the width.
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(children: message),
                if (button != null) button,
              ],
            )
          : Row(children: [...message, if (button != null) button]),
    );
  }
}
