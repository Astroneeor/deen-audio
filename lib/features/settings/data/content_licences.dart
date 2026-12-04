import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Licence texts bundled with the content (fonts, Quran text, chime), by
/// the name they are listed under on the open-source licences page.
const _bundledLicences = <String, String>{
  'Amiri Quran (font)': 'assets/fonts/AmiriQuran-OFL.txt',
  'Noto Serif, Noto Sans, Noto Naskh Arabic (fonts)':
      'assets/fonts/noto/OFL.txt',
  'Tanzil Quran text': 'assets/quran/TANZIL_LICENSE.txt',
  'Prayer chime': 'assets/sounds/CHIME-LICENSE.txt',
};

const _geoNames =
    'City names and coordinates for prayer times come from GeoNames '
    '(https://www.geonames.org), licensed under Creative Commons '
    'Attribution 4.0 International '
    '(https://creativecommons.org/licenses/by/4.0/). The list was reduced '
    'to larger cities and capitals and its coordinates rounded.';

/// Adds the bundled content's licences to Flutter's licence page, next to
/// the packages'. Call once at startup; the files are read only when the
/// page is opened.
void registerContentLicences({AssetBundle? bundle}) {
  LicenseRegistry.addLicense(() async* {
    final assets = bundle ?? rootBundle;
    for (final entry in _bundledLicences.entries) {
      try {
        yield LicenseEntryWithLineBreaks([
          entry.key,
        ], await assets.loadString(entry.value));
      } catch (_) {
        // A missing licence file must not empty the whole page.
      }
    }
    yield const LicenseEntryWithLineBreaks(['GeoNames city list'], _geoNames);
  });
}
