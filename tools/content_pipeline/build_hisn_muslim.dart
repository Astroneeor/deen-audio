/// Builds the bundled Hisn al-Muslim asset from hisnmuslim.com.
///
///   dart run tools/content_pipeline/build_hisn_muslim.dart [--include-english]
///
/// Fetches the Arabic index and all chapter files (and the English ones, to
/// check that both editions have the same items and to log the repairs the
/// published JSON needs), then writes:
///   assets/adhkar/hisn_muslim_ar.json        every chapter, Arabic unaltered
///   assets/adhkar/hisn_muslim_manifest.json  sha256, sources, licence, repairs
/// and, only with --include-english (permission pending, not bundled):
///   build/content_pipeline/hisn_muslim_en.json
library;

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'hisn_pipeline.dart';

Future<void> main(List<String> args) async {
  final english = args.contains('--include-english');
  final client = http.Client();
  final repairs = <String>[];
  final sources = <String>[];

  Future<String> fetch(String path) async {
    final url = '$hisnBase/$path';
    for (var attempt = 1; ; attempt++) {
      try {
        final res = await client
            .get(Uri.parse(url), headers: {'User-Agent': 'content-pipeline'})
            .timeout(const Duration(seconds: 30));
        if (res.statusCode != 200)
          throw HttpException('HTTP ${res.statusCode}');
        sources.add(url);
        final fixed = repairJson(
          const Utf8Decoder().convert(res.bodyBytes),
          source: path,
        );
        repairs.addAll(fixed.repairs);
        for (final r in fixed.repairs) {
          stderr.writeln('repair: $r');
        }
        // Be gentle with the site.
        await Future<void>.delayed(const Duration(milliseconds: 150));
        return fixed.json;
      } catch (e) {
        if (attempt == 3) rethrow;
        stderr.writeln('retry $path after $e');
        await Future<void>.delayed(Duration(seconds: attempt * 2));
      }
    }
  }

  try {
    final index = parseIndex(await fetch('ar/husn_ar.json'));
    stdout.writeln('${index.length} chapters');
    final ar = <int, List<HisnItem>>{};
    final en = <int, List<HisnItem>>{};
    for (final c in index) {
      ar[c.id] = parseChapter(await fetch('ar/${c.id}.json')).items;
      final e = parseChapter(await fetch('en/${c.id}.json')).items;
      en[c.id] = e;
      if (e.length != ar[c.id]!.length) {
        stderr.writeln(
          'note: chapter ${c.id} has ${ar[c.id]!.length} Arabic '
          'and ${e.length} English items',
        );
      }
    }

    final asset = encodeAsset(arabicAsset(index, ar));
    final files = {'assets/adhkar/hisn_muslim_ar.json': asset};
    final items = ar.values.fold<int>(0, (n, l) => n + l.length);
    final man = manifest(
      files: files,
      sources: sources,
      retrieved: DateTime.now(),
      repairs: repairs,
      chapters: index.length,
      items: items,
    );
    File('assets/adhkar/hisn_muslim_ar.json').writeAsStringSync(asset);
    File(
      'assets/adhkar/hisn_muslim_manifest.json',
    ).writeAsStringSync(encodeAsset(man));
    if (english) {
      final out = File('build/content_pipeline/hisn_muslim_en.json')
        ..createSync(recursive: true);
      out.writeAsStringSync(encodeAsset(englishAsset(index, en)));
      stdout.writeln('wrote ${out.path} (not bundled)');
    }
    stdout.writeln(
      'wrote ${index.length} chapters, $items adhkar, '
      '${repairs.length} repairs',
    );
  } finally {
    client.close();
  }
}
