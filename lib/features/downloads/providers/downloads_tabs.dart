import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_capabilities.dart';
import '../../quran/providers/qf_providers.dart';
import '../data/catalog.dart';
import 'download_providers.dart';

/// A shelf of the Downloads screen.
enum DownloadsTab {
  reciters('Reciters'),
  adhkar('Adhkar'),
  hadith('Hadith'),
  quranCom('Quran.com');

  const DownloadsTab(this.label);

  final String label;
}

/// Provides the shelves Downloads shows, in order. A shelf that could
/// never hold anything is left out rather than shown empty: Reciters and
/// Adhkar where audio cannot be kept (the web app), Adhkar until the
/// catalog has an adhkar pack, Quran.com in a build without Quran
/// Foundation access.
final downloadsTabsProvider = Provider<List<DownloadsTab>>((ref) {
  final catalog = ref.watch(catalogProvider).valueOrNull;
  final audio = ref.watch(platformCapabilitiesProvider).canDownloadFiles;
  final hasAdhkar =
      audio &&
      (catalog?.packs.any((p) => p.kind == PackKind.adhkarScans) ?? false);
  return [
    if (audio) DownloadsTab.reciters,
    if (hasAdhkar) DownloadsTab.adhkar,
    DownloadsTab.hadith,
    if (ref.watch(qfAvailableProvider)) DownloadsTab.quranCom,
  ];
});

/// The shelf a link into Downloads asks for ("Open Downloads" from the
/// Hadith screen wants Hadith). The screen switches to it and clears the
/// request; null when nothing is asked.
final downloadsTabRequestProvider = StateProvider<DownloadsTab?>((ref) => null);
