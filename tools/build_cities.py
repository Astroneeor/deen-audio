#!/usr/bin/env python3
"""Builds assets/geo/cities.tsv, the offline city list for prayer times.

Source: GeoNames (https://www.geonames.org), licensed CC BY 4.0. The app
credits it in Settings -> About -> Sources & licences; keep that entry when
this file is rebuilt.

1. Download the three sources into an EMPTY directory (not this one):

   curl -LO https://download.geonames.org/export/dump/cities15000.zip
   curl -LO https://download.geonames.org/export/dump/countryInfo.txt
   curl -LO https://download.geonames.org/export/dump/admin1CodesASCII.txt

2. Run from the repo root:

   python3 -I tools/build_cities.py <download-dir> assets/geo/cities.tsv

What is kept: every city of at least MIN_POPULATION people and every
national capital, largest first (so the app's search can rank by position).
Coordinates are rounded to 0.01 degree (about 1 km), which moves a prayer
time by a few seconds at most. No time zone is stored: the app shows times
in the device's own zone.

Output format (UTF-8, tab-separated, one record per line):

   # comment
   @<country code>\t<country name>
   <name>\t<ascii name, empty if the same>\t<region, empty unless needed
       to tell two cities of one country apart>\t<country code>\t<lat>\t<lon>
"""
import io
import sys
import zipfile
from collections import Counter
from pathlib import Path

MIN_POPULATION = 100_000
CITIES_ZIP = 'cities15000.zip'
COUNTRIES = 'countryInfo.txt'
REGIONS = 'admin1CodesASCII.txt'


def read_countries(path):
    names = {}
    for line in path.read_text(encoding='utf-8').splitlines():
        if not line or line.startswith('#'):
            continue
        cols = line.split('\t')
        names[cols[0]] = cols[4]
    return names


def read_regions(path):
    names = {}
    for line in path.read_text(encoding='utf-8').splitlines():
        cols = line.split('\t')
        if len(cols) >= 2:
            names[cols[0]] = cols[1]
    return names


def read_cities(path):
    with zipfile.ZipFile(path) as z:
        raw = z.read('cities15000.txt')
    for line in io.StringIO(raw.decode('utf-8')):
        c = line.rstrip('\n').split('\t')
        yield {
            'name': c[1],
            'ascii': c[2],
            'lat': float(c[4]),
            'lon': float(c[5]),
            'code': c[7],
            'country': c[8],
            'admin1': c[10],
            'population': int(c[14] or 0),
        }


def coord(value):
    text = f'{value:.2f}'.rstrip('0').rstrip('.')
    return '0' if text in ('-0', '') else text


def main(argv):
    if len(argv) != 3:
        sys.exit(__doc__)
    src, out = Path(argv[1]), Path(argv[2])
    countries = read_countries(src / COUNTRIES)
    regions = read_regions(src / REGIONS)

    kept = [
        c
        for c in read_cities(src / CITIES_ZIP)
        if c['country'] in countries
        and (c['population'] >= MIN_POPULATION or c['code'] == 'PPLC')
    ]
    kept.sort(key=lambda c: (-c['population'], c['name'], c['country']))

    twins = Counter((c['name'], c['country']) for c in kept)
    used = sorted({c['country'] for c in kept})
    lines = [
        '# Cities for prayer times. Data: GeoNames (geonames.org), CC BY 4.0.',
        '# Built by tools/build_cities.py; do not edit by hand.',
    ]
    lines += [f'@{code}\t{countries[code]}' for code in used]
    for c in kept:
        region = ''
        if twins[(c['name'], c['country'])] > 1:
            region = regions.get(f"{c['country']}.{c['admin1']}", '')
        ascii_name = '' if c['ascii'] == c['name'] else c['ascii']
        lines.append(
            '\t'.join(
                [
                    c['name'],
                    ascii_name,
                    region,
                    c['country'],
                    coord(c['lat']),
                    coord(c['lon']),
                ]
            )
        )
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text('\n'.join(lines) + '\n', encoding='utf-8')
    print(f'{len(kept)} cities in {len(used)} countries -> {out}')


if __name__ == '__main__':
    main(sys.argv)
