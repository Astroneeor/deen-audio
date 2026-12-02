#!/usr/bin/env python3
"""Points the reciter packs of assets/catalog/catalog.json at recordings
that have per-ayah timings, and records where those timings come from.

Quran.com (Quran Foundation) publishes, for each reciter and surah, a
full-surah MP3 on download.quranicaudio.com plus verse timings for exactly
that file:

    https://api.qurancdn.com/api/qdc/audio/reciters/<id>/audio_files?chapter=<n>&segments=true

The older QuranicAudio files (download.quranicaudio.com/quran/...) are
different edits (e.g. Al-Faatiha by al-Afasy is 51.9 s there, 46.5 s in the
Quran.com edit the timings describe), so the timings only fit the Quran.com
files. For every surah this script:

1. fetches the timings response and checks it describes that surah with one
   timing per ayah (ayah counts from assets/quran/quran_simple.json);
2. sends a HEAD to the audio URL the response names and takes the size from
   Content-Length (the API's own file_size is stale for some files);
3. writes url, sizeBytes and timingsUrl into the catalog file entry.

Pack and file ids, titles and file names are kept. Run from the repo root:

    python3 -I tools/build_catalog_timings.py

Nothing is written unless every surah of every pack verified.
"""
import json
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

CATALOG = Path('assets/catalog/catalog.json')
QURAN = Path('assets/quran/quran_simple.json')

# Catalog pack id -> Quran.com recitation id (GET /api/qdc/audio/reciters).
RECITERS = {
    'qa-alafasy': 7,             # Mishari Rashid al-`Afasy, Murattal
    'qa-abdulbaset-murattal': 2,  # AbdulBaset AbdulSamad, Murattal
    'qa-husary': 6,              # Mahmoud Khalil Al-Husary, Murattal
    'qa-minshawi': 9,            # Mohamed Siddiq al-Minshawi, Murattal
    'qa-sudais': 3,              # Abdur-Rahman as-Sudais, Murattal
}

TIMINGS_URL = ('https://api.qurancdn.com/api/qdc/audio/reciters/{rid}'
               '/audio_files?chapter={surah}&segments=true')

TIMINGS_NOTE = (
    'Ayah timings and these recordings: Quran.com (Quran Foundation), '
    'https://quran.com. Its terms (https://quran.com/terms-and-conditions, '
    '1.4) make its content available "for your personal, non-commercial use '
    'only".'
)

UA = {'User-Agent': 'deen-audio-catalog-builder'}


def get_json(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=60) as res:
        return json.load(res)


def head_size(url):
    req = urllib.request.Request(url, method='HEAD', headers=UA)
    with urllib.request.urlopen(req, timeout=60) as res:
        if res.status != 200:
            raise RuntimeError(f'{url}: HTTP {res.status}')
        return int(res.headers['Content-Length'])


def verify(rid, surah, ayah_count):
    url = TIMINGS_URL.format(rid=rid, surah=surah)
    files = get_json(url)['audio_files']
    if len(files) != 1 or files[0]['chapter_id'] != surah:
        raise RuntimeError(f'{url}: expected one file for surah {surah}')
    f = files[0]
    keys = [v['verse_key'] for v in f['verse_timings']]
    if keys != [f'{surah}:{a}' for a in range(1, ayah_count + 1)]:
        raise RuntimeError(f'{url}: timings do not cover every ayah')
    audio = f['audio_url']
    if not audio.startswith('https://download.quranicaudio.com/'):
        raise RuntimeError(f'{url}: unexpected audio host {audio}')
    return audio, head_size(audio), url


def main():
    counts = {s['number']: s['numberOfAyahs']
              for s in json.loads(QURAN.read_text(encoding='utf-8'))}
    catalog = json.loads(CATALOG.read_text(encoding='utf-8'))
    jobs = []
    for pack in catalog['packs']:
        rid = RECITERS.get(pack['id'])
        if rid is None:
            continue
        for f in pack['files']:
            jobs.append((f, rid, f['surahNumber']))
    with ThreadPoolExecutor(max_workers=8) as pool:
        results = list(pool.map(
            lambda j: verify(j[1], j[2], counts[j[2]]), jobs))
    for (f, _, _), (audio, size, timings) in zip(jobs, results):
        f['url'] = audio
        f['sizeBytes'] = size
        f['timingsUrl'] = timings
    for pack in catalog['packs']:
        if pack['id'] in RECITERS:
            pack['timingsNote'] = TIMINGS_NOTE
    CATALOG.write_text(
        json.dumps(catalog, indent=1, ensure_ascii=False) + '\n',
        encoding='utf-8')
    print(f'Verified {len(jobs)} files in {len(RECITERS)} packs.')


if __name__ == '__main__':
    sys.exit(main())
