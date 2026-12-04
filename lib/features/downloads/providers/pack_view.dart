import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/catalog.dart';
import '../data/download_models.dart';
import 'download_providers.dart';

/// A pack-level action a pack card can offer.
enum PackAction { pause, retry, resume, downloadAll }

/// What a pack card shows besides its progress: its actions (main one first)
/// and the reason of its first failed file, if any.
typedef PackView = ({List<PackAction> actions, String? failure});

/// Maps a pack's rows to its card actions. At most one of Pause (something
/// queued or running) / Retry (something failed) / Resume (something paused)
/// comes first; Download all follows whenever some catalog file has no row
/// yet, since resuming never starts those.
PackView packViewOf({required int total, required List<DownloadItem> items}) {
  bool any(Set<DownloadStatus> s) => items.any((i) => s.contains(i.status));
  final failed = items.where((i) => i.status == DownloadStatus.failed);
  return (
    actions: [
      if (any({DownloadStatus.queued, DownloadStatus.running}))
        PackAction.pause
      else if (failed.isNotEmpty)
        PackAction.retry
      else if (any({DownloadStatus.paused}))
        PackAction.resume,
      if (items.length < total) PackAction.downloadAll,
    ],
    failure: failed.isEmpty ? null : failed.first.error ?? 'Unknown error',
  );
}

/// Provides the actions and failure reason shown on one pack's card.
final packViewProvider = Provider.family<PackView, String>(
  (ref, packId) => packViewOf(
    total: ref.watch(packProgressProvider(packId)).total,
    items: ref.watch(packItemsProvider(packId)),
  ),
);

/// From this size on, "Download all" asks first: a whole reciter is one to
/// two gigabytes, a hadith collection a few megabytes.
const confirmDownloadBytes = 200 * 1024 * 1024;

/// The bytes "Download all" would fetch for [pack]: its files that have no
/// download row yet. Null when nothing is left, or when the catalog does
/// not give the size of one of them (the label is then left out).
int? remainingBytesOf(CatalogPack pack, List<DownloadItem> items) {
  final started = {for (final i in items) i.fileId};
  var total = 0;
  var any = false;
  for (final file in pack.files) {
    if (started.contains(file.id)) continue;
    final size = file.sizeBytes;
    if (size == null) return null;
    total += size;
    any = true;
  }
  return any ? total : null;
}

/// Provides [remainingBytesOf] for one pack (null: unknown or nothing left).
final packRemainingBytesProvider = Provider.family<int?, String>((ref, packId) {
  final pack = ref.watch(catalogProvider).valueOrNull?.pack(packId);
  if (pack == null) return null;
  return remainingBytesOf(pack, ref.watch(packItemsProvider(packId)));
});
