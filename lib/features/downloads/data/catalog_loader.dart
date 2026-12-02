import 'package:flutter/services.dart';

import 'catalog.dart';

/// Where the download catalog comes from. This step ships the bundled one
/// only; a later version can fetch a newer catalog from the owner's server.
abstract class CatalogLoader {
  Future<Catalog> load();
}

/// Loads the catalog bundled at [assetPath], followed by the packs of
/// [extraAssets] (none by default; for packs kept apart behind a flag).
class AssetCatalogLoader implements CatalogLoader {
  const AssetCatalogLoader({
    this.assetPath = 'assets/catalog/catalog.json',
    this.extraAssets = const [],
    this.bundle,
  });

  final String assetPath;
  final List<String> extraAssets;

  /// Defaults to [rootBundle].
  final AssetBundle? bundle;

  @override
  Future<Catalog> load() async {
    final b = bundle ?? rootBundle;
    var catalog = Catalog.parse(await b.loadString(assetPath));
    for (final extra in extraAssets) {
      catalog = Catalog.merge(
        catalog,
        Catalog.parse(await b.loadString(extra)),
      );
    }
    return catalog;
  }
}
