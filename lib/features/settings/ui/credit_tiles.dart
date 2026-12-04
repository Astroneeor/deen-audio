import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import 'about_tiles.dart';

/// One source credited in Settings → About → Sources & licences.
class Credit {
  const Credit(this.label, this.detail, this.url);

  final String label;
  final String detail;

  /// Shown as text; tapping the row opens it.
  final String url;
}

/// Every content source the app ships or downloads, with its terms. Tanzil's
/// terms require the source to be named with a link to tanzil.net; Quran
/// Foundation's require "Quran data provided by Quran Foundation".
const appCredits = [
  Credit(
    'Quran text',
    'Tanzil Project, Uthmani text · CC BY 3.0, unmodified',
    'https://tanzil.net',
  ),
  Credit(
    'Translation',
    'Saheeh International, via tanzil.net',
    'https://tanzil.net/trans/',
  ),
  Credit(
    'Arabic font',
    'Amiri Quran · SIL Open Font License',
    'https://amirifont.org',
  ),
  Credit(
    'Recitations',
    'QuranicAudio.com · personal use only',
    'https://quranicaudio.com',
  ),
  Credit(
    'Athan',
    'Optional download: "Beautiful adhan" by Adam-synagda, Wikimedia Commons · CC0 1.0',
    'https://commons.wikimedia.org/wiki/File:Beautiful_adhan.ogg',
  ),
  Credit(
    'Prayer chime',
    'Synthesised for Deen Audio · CC0 1.0',
    'https://creativecommons.org/publicdomain/zero/1.0/',
  ),
  Credit(
    'Ayah timings',
    'Quran.com (Quran Foundation) · personal, non-commercial use',
    'https://quran.com',
  ),
  Credit(
    'Quran.com',
    'Quran data provided by Quran Foundation · downloaded on request, kept '
        'up to date through Content Sync; each edition credited to its author',
    'https://quran.foundation',
  ),
  Credit(
    'Adhkar',
    'Hisn al-Muslim (حصن المسلم), Sa\'id al-Qahtani · free to distribute, '
        'complete and unaltered · وقف لله تعالى',
    'https://www.hisnmuslim.com',
  ),
  Credit(
    'Hadith EN',
    'HadeethEnc.com, Encyclopedia of Translated Prophetic Hadiths · '
        'downloaded on request, texts unaltered, credited with version',
    'https://hadeethenc.com',
  ),
  Credit(
    'Hadith AR',
    'fawazahmed0/hadith-api (Unlicense) · the six books, Muwatta Malik, '
        'Nawawi 40 and Qudsi 40 in Arabic, downloaded on request',
    'https://github.com/fawazahmed0/hadith-api',
  ),
  Credit(
    'UI fonts',
    'Noto Serif, Noto Sans, Noto Naskh Arabic · SIL OFL 1.1',
    'https://notofonts.github.io',
  ),
  Credit(
    'Cities',
    'GeoNames · CC BY 4.0 · city names and coordinates for prayer times, '
        'reduced to larger cities',
    'https://www.geonames.org',
  ),
];

/// A credit row: label, detail and URL as text. Tap opens the URL in the
/// browser (or copies it where no browser can be started).
class CreditTile extends ConsumerWidget {
  const CreditTile(this.credit, {super.key});

  final Credit credit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return InkWell(
      onTap: () => openOrCopyLink(context, ref, credit.url),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              credit.label,
              style: TextStyle(color: context.sk.textMuted, fontSize: 14),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    credit.detail,
                    textAlign: TextAlign.end,
                    style: TextStyle(color: context.sk.textMuted, fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    credit.url,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: context.sk.accentText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
