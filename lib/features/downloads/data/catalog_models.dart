/// What a catalog pack contains.
enum PackKind {
  /// Full-surah recitation MP3s by one reciter (registered as Quran tracks).
  quranReciter,

  /// Scanned adhkar pages (images or PDF); not registered as tracks.
  adhkarScans,

  /// A clearly licensed athan recording for prayer alerts; not registered as
  /// a track, offered from Settings → Athan rather than the Downloads shelves.
  athanAudio,

  /// A hadith collection, imported into the hadith tables once downloaded.
  hadithCollection,

  /// A Quran translation (Quran Foundation, via Content Sync).
  quranTranslation,

  /// A tafsir (Quran Foundation, via Content Sync).
  tafsir,

  /// Word-by-word translations (Quran Foundation, via Content Sync).
  wordByWord;

  /// Packs whose files are imported into content tables after download
  /// (stored under `content/`; everything else under `audio/`).
  bool get isImported => this == hadithCollection;
}

/// How an imported pack's file is read (see ContentPackInstaller).
enum PackFormat {
  /// HadeethEnc.com versioned CSV, plus its categories API.
  hadeethencCsv('hadeethenc-csv'),

  /// fawazahmed0/hadith-api Arabic edition JSON.
  fawazEdition('fawaz-edition');

  const PackFormat(this.id);

  /// The name used in catalog.json.
  final String id;
}

/// One downloadable file of a [CatalogPack].
class CatalogFile {
  const CatalogFile({
    required this.id,
    required this.title,
    required this.url,
    required this.fileName,
    this.sizeBytes,
    this.checksum,
    this.checksumAlgo,
    this.surahNumber,
    this.timingsUrl,
  });

  /// Globally unique; the `download_items` primary key.
  final String id;
  final String title;
  final Uri url;
  final int? sizeBytes;

  /// Hex digest of the whole file, checked when present.
  final String? checksum;

  /// One of [Catalog.checksumAlgos].
  final String? checksumAlgo;

  /// 1–114; required for [PackKind.quranReciter] files.
  final int? surahNumber;

  /// Plain file name (no directories) the file is saved under.
  final String fileName;

  /// Per-ayah timings for exactly this recording (a Quran.com recitation
  /// response), fetched with the audio and saved beside it. Reciter files
  /// only; null when the source publishes none.
  final Uri? timingsUrl;
}

/// A downloadable set of files from one source, with its attribution.
class CatalogPack {
  const CatalogPack({
    required this.id,
    required this.kind,
    required this.title,
    required this.sourceName,
    required this.sourceUrl,
    required this.files,
    this.subtitle,
    this.licenceNote,
    this.timingsNote,
    this.version,
    this.attribution,
    this.language,
    this.titleArabic,
    this.format,
    this.updateCheckUrl,
    this.updateUrlTemplate,
  });

  final String id;
  final PackKind kind;
  final String title;

  /// Style or riwayah, e.g. "Murattal".
  final String? subtitle;
  final String sourceName;

  /// The source's page for this pack, shown for attribution.
  final String sourceUrl;

  /// The source's stated terms, quoted or summarised.
  final String? licenceNote;

  /// Where the files' ayah timings come from and the terms they carry.
  final String? timingsNote;
  final List<CatalogFile> files;

  /// The source's version of the files (imported packs: required).
  final String? version;

  /// The credit to show wherever the content appears (imported packs:
  /// required), e.g. "HadeethEnc.com".
  final String? attribution;

  /// Language code of the content (`en`, `ar`).
  final String? language;
  final String? titleArabic;

  /// How the file is imported (imported packs: required).
  final PackFormat? format;

  /// Whether a web page may download this pack. HadeethEnc's CSV host sends
  /// no `Access-Control-Allow-Origin` header, so a browser refuses the
  /// response; the other hosts in the catalog allow any origin.
  bool get fetchableInBrowser => format != PackFormat.hadeethencCsv;

  /// Page announcing newer versions; `{version}` is replaced by the
  /// installed version.
  final String? updateCheckUrl;

  /// Download URL of a newer version; `{version}` is replaced by it.
  final String? updateUrlTemplate;
}
