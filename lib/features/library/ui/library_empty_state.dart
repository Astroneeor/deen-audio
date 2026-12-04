import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/track.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/widgets/star_specks.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../../downloads/ui/open_downloads.dart';
import '../providers/library_providers.dart';

/// Shown in place of the track list when there is nothing to list:
/// a scan in progress, a filter with no matches, or an empty library.
class LibraryEmptyState extends ConsumerWidget {
  final bool isScanning;

  /// The active type filter when the library itself is not empty but has no
  /// tracks of that type; null otherwise.
  final TrackType? emptyFilter;

  /// True when the library has tracks but none is a favourite (with the
  /// Favourites filter on).
  final bool emptyFavourites;

  const LibraryEmptyState({
    super.key,
    required this.isScanning,
    this.emptyFilter,
    this.emptyFavourites = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isScanning) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              const ShimmerBox(width: 280, height: 14),
              const SizedBox(height: SakinaShape.space3),
            ],
            const SizedBox(height: SakinaShape.space2),
            Text('Scanning…', style: TextStyle(color: context.sk.textMuted)),
          ],
        ),
      );
    }

    if (emptyFavourites) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_border, size: 40, color: context.sk.brass),
            const SizedBox(height: SakinaShape.space4),
            Text('No favourites yet', style: context.display(18)),
            const SizedBox(height: SakinaShape.space2),
            Text(
              emptyFilter == null
                  ? 'Tap the heart on a track to keep it here.'
                  : 'No ${emptyFilter!.label} favourites yet.',
              style: TextStyle(color: context.sk.textMuted, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (emptyFilter != null) {
      return Center(
        child: Text(
          'No ${emptyFilter!.label} tracks in your library',
          style: TextStyle(color: context.sk.textMuted, fontSize: 13),
          textAlign: TextAlign.center,
        ),
      );
    }

    final caps = ref.watch(platformCapabilitiesProvider);
    // Scrolls rather than overflowing when the window is very short.
    return StarSpecks(
      seed: 5,
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.folder_open_outlined,
                size: 64,
                color: context.sk.accentText.withValues(alpha: 0.35),
              ),
              const SizedBox(height: 20),
              Text('Your library is empty', style: context.display(20)),
              const SizedBox(height: 8),
              Text(
                !caps.canScanFolders
                    ? 'Recitation is streamed in the web app: open a surah '
                          'in the Quran tab and press play.\n'
                          'Downloading recitations or importing your own '
                          'audio needs the desktop app.'
                    : 'Download recitations, or choose a folder of your own audio\n'
                          '(for example ~/HalalAudio/) to import it.',
                style: TextStyle(color: context.sk.textMuted, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (caps.canScanFolders)
                    ElevatedButton.icon(
                      onPressed: () =>
                          ref.read(scanNotifierProvider.notifier).pickAndScan(),
                      icon: const Icon(Icons.folder_open_outlined, size: 18),
                      label: const Text('Choose a folder'),
                    ),
                  if (caps.canDownloadFiles)
                    OutlinedButton.icon(
                      onPressed: () =>
                          openDownloads(context, ref, DownloadsTab.reciters),
                      icon: const Icon(Icons.download_outlined, size: 18),
                      label: const Text('Browse downloads'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
