import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/platform/platform_capabilities.dart';
import '../../../core/models/track.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../data/library_scanner.dart';
import '../providers/library_providers.dart';
import 'library_empty_state.dart';
import 'library_filter_bar.dart';
import 'track_list_tile.dart';

/// Main library screen — filter tabs, scrollable track list, scan button.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredAsync = ref.watch(filteredTracksProvider);
    final scanState = ref.watch(scanNotifierProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Header(scanState: scanState),
        const LibraryFilterBar(),
        Divider(height: 1, color: context.sk.rule),
        Expanded(
          child: filteredAsync.when(
            data: (tracks) => tracks.isEmpty
                ? LibraryEmptyState(
                    isScanning: scanState.isLoading,
                    // Non-null when the library has tracks, just none of
                    // the selected type.
                    emptyFilter: _libraryHasTracks(ref)
                        ? ref.watch(trackTypeFilterProvider)
                        : null,
                    emptyFavourites:
                        _libraryHasTracks(ref) &&
                        ref.watch(favouritesOnlyProvider),
                  )
                : _TrackList(tracks: tracks),
            loading: () => const _TrackListSkeleton(),
            error: (e, _) => Center(
              child: Text(
                'Error loading library: $e',
                style: TextStyle(color: context.sk.alertText),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

bool _libraryHasTracks(WidgetRef ref) =>
    ref.watch(tracksStreamProvider).valueOrNull?.isNotEmpty ?? false;

// ── Header ────────────────────────────────────────────────────────────────────

class _Header extends ConsumerWidget {
  final AsyncValue<String?> scanState;

  const _Header({required this.scanState});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isScanning = scanState.isLoading;
    final folder = scanState.valueOrNull;
    final folderName = folder == null ? null : p.basename(folder);
    // A phone has the title in its top bar, and no folder to name or scan.
    if (context.isCompact && !scanState.hasError && !isScanning) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!context.isCompact)
                  Text('Library', style: context.display(SakinaType.xl)),
                if (scanState.hasError)
                  Text(
                    scanState.error is NetworkFolderException
                        ? '${scanState.error}'
                        : 'Scan failed: ${scanState.error}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.sk.alertText, fontSize: 11),
                  )
                else if (folderName != null)
                  Text(
                    folderName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.sk.textMuted, fontSize: 12),
                  ),
              ],
            ),
          ),
          if (isScanning)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const ShimmerBox(width: 16, height: 16),
                  const SizedBox(width: SakinaShape.space2),
                  Text(
                    'Scanning…',
                    style: TextStyle(color: context.sk.textMuted, fontSize: 13),
                  ),
                ],
              ),
            )
          else
            _ScanButton(),
        ],
      ),
    );
  }
}

class _ScanButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // No folders to scan in the web app, nor from a phone-sized window.
    if (!ref.watch(platformCapabilitiesProvider).canScanFolders ||
        context.isCompact) {
      return const SizedBox.shrink();
    }
    final hasFolder = ref.watch(scanNotifierProvider).valueOrNull != null;

    return TextButton.icon(
      // Re-reads the folder (or asks for one); Settings changes the folder.
      onPressed: () => ref.read(scanNotifierProvider.notifier).rescan(),
      icon: Icon(
        hasFolder ? Icons.refresh : Icons.folder_open_outlined,
        size: 16,
      ),
      label: Text(hasFolder ? 'Rescan' : 'Scan Folder'),
      style: TextButton.styleFrom(
        foregroundColor: context.sk.accentText,
        textStyle: const TextStyle(
          fontFamily: SakinaType.text,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

// ── Track list ────────────────────────────────────────────────────────────────

class _TrackList extends StatelessWidget {
  final List<Track> tracks;

  const _TrackList({required this.tracks});

  @override
  Widget build(BuildContext context) {
    // Fixed-height rows: the list lays out by arithmetic, not by measuring.
    return ListView.builder(
      itemCount: tracks.length,
      itemExtent: TrackListTile.height,
      itemBuilder: (_, i) => TrackListTile(
        key: ValueKey(
          tracks[i].trackKey.isEmpty ? tracks[i].filePath : tracks[i].trackKey,
        ),
        track: tracks[i],
        queue: tracks,
        index: i,
      ),
    );
  }
}

// ── Loading skeleton ──────────────────────────────────────────────────────────

class _TrackListSkeleton extends StatelessWidget {
  const _TrackListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: 8,
      separatorBuilder: (_, __) =>
          Divider(height: 1, color: context.sk.rule, indent: 72),
      itemBuilder: (_, __) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            ShimmerBox(width: 38, height: 38),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShimmerBox(width: double.infinity, height: 13),
                  SizedBox(height: 6),
                  ShimmerBox(width: 120, height: 11),
                ],
              ),
            ),
            SizedBox(width: 12),
            ShimmerBox(width: 36, height: 12),
          ],
        ),
      ),
    );
  }
}
