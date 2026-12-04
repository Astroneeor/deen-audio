# Content licences

Last checked: 4 December 2026.

**The code** of Deen Audio (everything under `lib/`, `tool/`, `tools/`,
`server/`, `supabase/`, `web/` and the platform folders, apart from the
content listed below) is licensed under the GNU General Public License,
version 3. See [LICENSE](LICENSE).

**The texts, audio and fonts are not under the GPL.** Each belongs to its
own source and comes with that source's terms. The GPL gives you no rights
to them. If you fork, repackage or sell the app, you need to meet each
source's terms yourself, and several of them do not allow commercial use.

This file is a record of what the maintainer found, with links so you can
read the terms yourself. **It is not legal advice**, and it does not grant
or confirm any permission.

How to read the "Checked" column:

- **Repo**: the statement is in a licence file in this repository.
- **Page, 4 Dec 2026**: the source's own page was fetched on that date and
  said this. The pages were read through an automated summarising tool, so
  read them yourself before relying on the wording.
- **Not verified**: nobody has confirmed it against the source.

## Bundled with the app

| What | Source | Files | Licence / terms | Attribution required | Checked | Open questions |
|---|---|---|---|---|---|---|
| Quran text (Uthmani, version 1.1) and surah metadata | [Tanzil Project](https://tanzil.net) | `assets/quran/quran_simple.json`, built by `tools/build_quran_assets.py` | [Creative Commons Attribution 3.0](https://creativecommons.org/licenses/by/3.0/), with Tanzil's terms: verbatim copies only, **changing the text is not allowed**, keep the copyright notice in derived files. Metadata (`quran-data.xml`): "cc-by" | Name Tanzil Project as the source and link to tanzil.net. Done in Settings → About and in `assets/quran/TANZIL_LICENSE.txt` | Repo (`assets/quran/TANZIL_LICENSE.txt`) | None known |
| English Quran translation, Saheeh International (`en.sahih`) | [tanzil.net/trans](https://tanzil.net/trans/) | `assets/quran/translation_en.json` | Tanzil's translations page: "The translations provided at this page are for non-commercial purposes only. If used otherwise, you need to obtain necessary permission from the translator or the publisher." The file's own header gives name, translator and source but no licence | Credit Saheeh International and Tanzil. Done in Settings → About | Page, 4 Dec 2026. The header is in the repo | **Open.** Whether a free, open-source app may bundle it and ship through app stores has not been confirmed by Tanzil or the publisher. Asking them is planned and no answer exists yet. If permission is not granted, the translation leaves the bundle. Do not add donations, payments or ads while this is open |
| Adhkar, Arabic: Hisn al-Muslim, Sa'id ibn Ali ibn Wahf al-Qahtani | [hisnmuslim.com](https://www.hisnmuslim.com) (its developer API) | `assets/adhkar/hisn_muslim_ar.json`, `assets/adhkar/hisn_muslim_manifest.json`, built by `tools/content_pipeline/` | Recorded in the manifest as "Free to distribute, unaltered and complete (وقف لله تعالى)". The text is shipped unaltered apart from JSON repairs that the pipeline logs | Author and hisnmuslim.com. Done in Settings → About and in the manifest | **Not verified.** The site's front page, fetched 4 Dec 2026, showed no licence or permission statement. The wording in the manifest is the maintainer's reading | **Open.** Find and link the statement that grants free distribution, or ask the site |
| Adhkar, English translation and audio | hisnmuslim.com | **Not bundled.** The app's adhkar are Arabic only | No terms found | n/a | Not verified | **Permission pending.** Stays out until the site answers. (`DEEN_ADHKAR_ENGLISH` is a developer switch for a build that has the text; published builds do not) |
| Quran font: Amiri Quran | [Amiri Project](https://amirifont.org), copy from [google/fonts](https://github.com/google/fonts/tree/main/ofl/amiriquran) | `assets/fonts/AmiriQuran-Regular.ttf` (complete, unmodified) | [SIL Open Font License 1.1](https://openfontlicense.org) | Keep the copyright notice and licence with the font: `assets/fonts/AmiriQuran-OFL.txt`. Credited in Settings → About | Repo | None known |
| Interface fonts: Noto Serif, Noto Sans, Noto Naskh Arabic | [Noto Project](https://notofonts.github.io) | `assets/fonts/noto/*.ttf`. The four Latin files are subsets made by `tool/subset_fonts.py`; Noto Naskh Arabic is complete | SIL Open Font License 1.1 | Keep the notice and licence: `assets/fonts/noto/OFL.txt`. Credited in Settings → About | Repo | Small one: `assets/fonts/noto/OFL.txt` describes the files as copies of the upstream fonts, but the four Latin files are subsets (modified versions under the OFL). The note should say so |
| Web app default font (a Latin cut of Noto Sans, served from the app's own site so no font is fetched from Google) | Noto Project | `web/fallback-fonts/roboto/v32/*.woff2` (the folder name is the path Flutter's web engine asks for; the font is not Roboto) | SIL Open Font License 1.1 | Same as above | Not verified: there is no licence file beside this file, and its origin is stated only in `docs/web-app.md` | Put a copy of the OFL notice in `web/fallback-fonts/` |
| Prayer chime | Made for this project by `tool/make_chime.py` (sine waves, no samples) | `assets/sounds/chime.wav` | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | None | Repo (`assets/sounds/CHIME-LICENSE.txt`) | None |
| City list for prayer times (about 6,400 cities: name, country, coordinates rounded to 0.01 degree) | [GeoNames](https://www.geonames.org), `cities15000`, `countryInfo.txt`, `admin1CodesASCII.txt` | `assets/geo/cities.tsv` (built by `tools/build_cities.py`) | Creative Commons Attribution 4.0, as stated by the build script and the file's header | Yes: credit GeoNames. Shown in Settings, About, "Sources & licences" and in the licence page | **Not verified** against geonames.org on the date above; the statement is the one in `tools/build_cities.py` | Confirm the CC BY 4.0 wording on geonames.org. The list is a reduced, rounded extract, which the credit should keep saying |
| App and tray icons | Made for this project | `assets/tray/`, `web/icons/`, platform icon files | Same licence as the code | None | Repo (generated by `tool/generate_app_icons.py`, `tool/generate_tray_icons.py`) | None |

## Fetched while the app runs

None of this is in the repository or in the installers. The app fetches it
from the source when the user asks (see [PRIVACY.md](PRIVACY.md) for when).
`assets/catalog/catalog.json` lists the addresses and carries a
`licenceNote` for each pack.

| What | Source and host | How it is used | Licence / terms | Attribution required | Checked | Open questions |
|---|---|---|---|---|---|---|
| Recitation audio, five reciters (al-Afasy, AbdulBaset murattal, al-Husary, al-Minshawi, as-Sudais) | QuranicAudio / Quran.com, `download.quranicaudio.com/qdc/...` | Streamed on play; on desktop also downloaded and kept if the user chooses | [QuranicAudio About](https://quranicaudio.com/about): "Mp3s on this site may be downloaded and used for personal use free of charge. However, you may not use these files for commercial purposes…". The [Quran Foundation Developer Terms](https://api-docs.quran.foundation/legal/developer-terms/) say recordings streamed or downloaded directly from hosts including `download.quranicaudio.com` are Quran Foundation Content under those terms; they ask apps to credit Quran Foundation and the reciter, not to rehost the files, and to keep downloaded files no longer than one week unless their offline-download conditions are met | Settings → About credits "QuranicAudio.com"; each pack shows its reciter and source | Both pages, 4 Dec 2026 | **Open.** (1) "Personal use" is granted to a listener; whether an app may offer these files to its users is not stated. (2) The app keeps downloads with no one-week limit; whether it meets the offline-download conditions has not been checked. (3) The credit does not yet name Quran Foundation for the recordings. Asking Quran Foundation is planned and no answer exists yet. If the answer is no: stream only, or no catalog |
| Ayah timings for those recordings | Quran.com, `api.qurancdn.com/api/qdc/audio/reciters/<id>/audio_files?...&segments=true` | Fetched once per surah, stored on the device, used for follow-along and hifz loops | No terms were found for this endpoint. It is the one Quran.com's own site uses, not the documented developer API. [Quran.com's terms](https://quran.com/terms-and-conditions) make content available "for your personal, non-commercial use only" (1.4) and prohibit using the service "to send automated queries" (2.2) | "Ayah timings: Quran.com (Quran Foundation)" in Settings → About | Terms page, 4 Dec 2026. Permission for third-party apps: **not verified** | **Open.** Whether a third-party app may call this endpoint at all. If not: move to the documented Quran Foundation API once approved, or ship without follow-along |
| Translations, tafsir and word-by-word from Quran.com | Quran Foundation Content API (`apis.quran.foundation`), directly or through the maintainer's proxy (`server/qf-proxy`) | Only in builds given API settings; the published 0.1.x desktop builds have none. Downloaded on request, kept current through Content Sync at least every 7 days, removed with the pack | [Quran Foundation Developer Terms](https://api-docs.quran.foundation/legal/developer-terms/): offering their content or raw API data to others as data is not permitted, and it may not be put in a public repository; stored content must come through Content Sync and be refreshed at least every 7 days; serving it from a developer-controlled backend inside the app's own experience is "not, by itself, redistribution". Each translation or tafsir also has its own author or publisher | "Quran data provided by Quran Foundation", plus each edition's author. Shown in Settings → About and with the content | Page, 4 Dec 2026 | **Open.** The app is not yet an approved Quran Foundation client. The proxy has to be declared in that application. Individual translations may carry further terms from their publishers |
| English hadith: Encyclopedia of Translated Prophetic Hadiths | [HadeethEnc.com](https://hadeethenc.com/en/home), `hadeethenc.com` (one CSV file and the category API) | Desktop only. Downloaded on request, imported unchanged, shown with its version; the user can check for a newer version | HadeethEnc's page says the translations "can be downloaded and republished" on these terms: no modification, addition or deletion; clearly refer to the publisher and source (HadeethEnc.com); mention the version number; keep the version information inside the document; notify the source of any note on the translation; update to the latest version; no inappropriate advertisements | "HadeethEnc.com" and the version, shown under the hadith screens and in Settings → About | Page, 4 Dec 2026. The [API documentation](https://documenter.getpostman.com/view/5211979/TVev3j7q) could not be read by the tool | The update is offered, not automatic, so a user can stay on an old version. Mirroring or proxying the file (which the web app would need) has not been agreed; the pack is hidden on web |
| Arabic hadith: al-Bukhari, Muslim, Abu Dawud, at-Tirmidhi, an-Nasa'i, Ibn Majah, Muwatta Malik, an-Nawawi's Forty, Forty Qudsi | [fawazahmed0/hadith-api](https://github.com/fawazahmed0/hadith-api) at commit `df57907`, served by `cdn.jsdelivr.net` | Downloaded on request, Arabic only. The edition without diacritics is used for search; the displayed text is not altered | The repository is under [the Unlicense](https://unlicense.org) (public domain dedication) | None required. Credited anyway as "fawazahmed0/hadith-api (Unlicense)" with the commit | GitHub page, 4 Dec 2026 (licence shown as "Unlicense"; the licence file itself was not opened) | **Open.** The repository does not say on its front page which printed editions the Arabic text was taken from (it points to a References file that was not read), so the licence of the repository cannot settle the status or the accuracy of the underlying text |
| Athan recording: "Beautiful adhan" by Adam-synagda | [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Beautiful_adhan.ogg), `upload.wikimedia.org` (Commons' MP3 rendering) | Desktop only. Optional download | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | None. Credited in Settings → About | Page, 4 Dec 2026 | None known |

## The user's own files

The library plays audio files the user points it at. The app ships no music
and no audio of its own apart from the chime. The user is responsible for
the rights to their own files.

## Software libraries

Flutter, the Dart packages in `pubspec.yaml`, SQLite and libmpv (bundled in
the Windows and Linux builds through `media_kit`) are software, each under
its own licence. They are not covered by this file. A full list of their
licences has not been compiled here yet.

## What this means in practice

- **Non-commercial terms apply to parts of the content** (Saheeh
  International, QuranicAudio, Quran.com). The app is free and has no ads.
  Anyone who wants to charge for it, add advertising or take donations tied
  to it needs to resolve those terms first.
- **The app never edits a source text.** Tanzil and HadeethEnc both forbid
  changes, and the same rule is applied to every other text.
- **Open questions above are not permissions.** Until a rights holder
  answers, the fallback for each item is to remove or hide it.
- **To report a problem** with a credit, a licence statement or a text, open
  an issue on the project's GitHub page. Rights holders who want something
  changed or removed can do the same, and will be answered first.
