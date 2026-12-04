#!/usr/bin/env python3
"""Subsets the four bundled Noto Latin fonts (Noto Sans / Noto Serif, regular
and bold) to the scripts the app can show with them, which roughly halves the
web app's font download. The Arabic fonts (Amiri Quran, Noto Naskh Arabic)
are never touched.

Needs fontTools (`pyftsubset`), which is not a project dependency:

    python3 -m venv --without-pip build/fonttools_venv
    python3 -m pip --python build/fonttools_venv/bin/python install fonttools brotli
    build/fonttools_venv/bin/python tool/subset_fonts.py <originals dir>

<originals dir> holds the full NotoSans-*.ttf / NotoSerif-*.ttf as released
(github.com/notofonts/latin-greek-cyrillic); the subsets are written to
assets/fonts/noto/. Subsetting an already subset font only loses glyphs, so
always start from the originals. `--check` writes nothing and reports what
the files in assets/fonts/noto/ cover.

Kept:
  Basic Latin, Latin-1 Supplement, Latin Extended-A and -B
  IPA and spacing modifier letters (the transliteration ʿ ʾ ʻ ʼ are here)
  Combining diacritical marks (macron, dot below, ...)
  Greek and Cyrillic (downloaded translations, e.g. Russian)
  Latin Extended Additional (ḥ ṣ ḍ ṭ ẓ and Vietnamese)
  General punctuation, superscripts, currency, letterlike, number forms,
  the mathematical operators and arrows the fonts have, ligature forms
Dropped: Cyrillic and Greek extended blocks, Latin Extended-C/D/E, phonetic
extensions, Devanagari marks and other rarely used ranges.
Layout features (kerning, ligatures, mark positioning), hinting and the name
table (licence) are kept, so text is set exactly as with the full fonts.

It also writes the web app's default font, web/fallback-fonts/roboto/...:
Flutter's web engine insists on downloading "Roboto" as its last-resort font
from <fontFallbackBaseUrl>/roboto/v32/<that file name> (see
web/flutter_bootstrap.js). The file is Noto Sans cut down to Latin and
punctuation, as woff2: text reaches it only when a style names no bundled
family at all.
"""
import pathlib
import sys

from fontTools import subset
from fontTools.ttLib import TTFont

FONTS = ["NotoSans-Regular.ttf", "NotoSans-Bold.ttf", "NotoSerif-Regular.ttf", "NotoSerif-Bold.ttf"]
TARGET = pathlib.Path("assets/fonts/noto")
# The exact path the web engine asks for under fontFallbackBaseUrl.
WEB_DEFAULT = pathlib.Path("web/fallback-fonts/roboto/v32/KFOmCnqEu92Fr1Me4GZLCzYlKw.woff2")
WEB_DEFAULT_RANGES = [(0x0020, 0x007E), (0x00A0, 0x017F), (0x2010, 0x2027), (0x2030, 0x203A), (0xFFFD, 0xFFFD)]

RANGES = [
    (0x0000, 0x024F),  # Basic Latin .. Latin Extended-B
    (0x0250, 0x02FF),  # IPA, spacing modifier letters
    (0x0300, 0x036F),  # combining diacritical marks
    (0x0370, 0x03FF),  # Greek
    (0x0400, 0x052F),  # Cyrillic, Cyrillic Supplement
    (0x1E00, 0x1EFF),  # Latin Extended Additional
    (0x2000, 0x206F),  # general punctuation
    (0x2070, 0x209F),  # superscripts and subscripts
    (0x20A0, 0x20CF),  # currency
    (0x2100, 0x218F),  # letterlike, number forms
    (0x2190, 0x21FF),  # arrows
    (0x2200, 0x22FF),  # mathematical operators
    (0x25A0, 0x25FF),  # geometric shapes
    (0xFB00, 0xFB06),  # Latin ligatures
    (0xFEFF, 0xFEFF),
    (0xFFFD, 0xFFFD),
]

# What must survive whatever else changes: checked after every run.
REQUIRED = (
    "ABCXYZabcxyz0123456789 .,;:!?'\"()[]{}@#%&*+-/=<>_|~"
    "ÀÉÎÕÜßàéîõüÿçñ¡¿«»·×÷°©"  # Latin-1
    "ĀāĒēĪīŌōŪūŠšŽžĞğİıŁłŒœ"  # Latin Extended-A
    "ḤḥṢṣḌḍṬṭẒẓḎḏṮṯḪḫĠġ"  # transliteration: dots and lines below, above
    "ʿʾʻʼ"  # ayn, hamza, okina, modifier apostrophe
    "̣̱̄̇"  # combining macron, dot below, macron below, dot above
    "–—‘’“”†‡•…‰′″‹›  ​‎‏‪‫‬"  # punctuation, bidi marks
)


def covered(font: pathlib.Path) -> set:
    return set(TTFont(font).getBestCmap())


def subset_one(source: pathlib.Path, target: pathlib.Path, ranges=None, flavor=None) -> None:
    options = subset.Options()
    options.flavor = flavor
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.name_languages = ["*"]
    options.notdef_outline = True
    options.glyph_names = False
    options.hinting = True
    options.legacy_kern = True
    options.symbol_cmap = True
    options.prune_unicode_ranges = True
    font = subset.load_font(str(source), options)
    wanted = [cp for lo, hi in (ranges or RANGES) for cp in range(lo, hi + 1)]
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=wanted)
    subsetter.subset(font)
    subset.save_font(font, str(target), options)


def check(font: pathlib.Path) -> list:
    have = covered(font)
    return sorted({ch for ch in REQUIRED if ord(ch) not in have})


def main() -> None:
    args = [a for a in sys.argv[1:] if a != "--check"]
    if "--check" in sys.argv:
        for name in FONTS:
            missing = check(TARGET / name)
            size = (TARGET / name).stat().st_size
            print(f"{name}: {size:,} bytes, {len(covered(TARGET / name))} characters, missing required: {missing}")
        return
    if len(args) != 1:
        raise SystemExit(__doc__)
    originals = pathlib.Path(args[0])
    for name in FONTS:
        source = originals / name
        before = source.stat().st_size
        chars_before = len(covered(source))
        subset_one(source, TARGET / name)
        missing = check(TARGET / name)
        if missing:
            raise SystemExit(f"error: {name} lost required characters: {missing}")
        after = (TARGET / name).stat().st_size
        print(f"{name}: {before:,} -> {after:,} bytes, {chars_before} -> {len(covered(TARGET / name))} characters")
    WEB_DEFAULT.parent.mkdir(parents=True, exist_ok=True)
    subset_one(originals / "NotoSans-Regular.ttf", WEB_DEFAULT, WEB_DEFAULT_RANGES, "woff2")
    print(f"{WEB_DEFAULT}: {WEB_DEFAULT.stat().st_size:,} bytes, {len(covered(WEB_DEFAULT))} characters")


if __name__ == "__main__":
    main()
