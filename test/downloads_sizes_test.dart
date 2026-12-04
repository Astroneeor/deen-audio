// Downloads: how much a download is before it starts, a confirmation for
// the big ones, and links that land on the right shelf.
import 'dart:convert';

import 'package:deen_audio/features/downloads/data/catalog.dart';
import 'package:deen_audio/features/downloads/data/download_models.dart';
import 'package:deen_audio/features/downloads/providers/downloads_tabs.dart';
import 'package:deen_audio/features/downloads/providers/pack_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/downloads_screen_harness.dart';

const _mb = 1024 * 1024;

/// One reciter whose three surahs come to [each] bytes apiece.
Catalog _reciter(int? each) => Catalog.parse(
  jsonEncode({
    'version': 1,
    'packs': [
      {
        'id': 'big',
        'kind': 'quranReciter',
        'title': 'Big Reciter',
        'sourceName': 'Example Source',
        'sourceUrl': 'https://example.com/reciter',
        'files': [
          for (final n in [1, 2, 3])
            {
              'id': 'big-00$n',
              'title': '$n. Surah',
              'url': 'https://example.com/audio/00$n.mp3',
              'sizeBytes': ?each,
              'surahNumber': n,
              'fileName': '00$n.mp3',
            },
        ],
      },
    ],
  }),
);

void main() {
  test('what is left to download counts only files not yet started', () {
    final pack = _reciter(100 * _mb).pack('big')!;
    expect(remainingBytesOf(pack, const []), 300 * _mb);
    expect(
      remainingBytesOf(pack, [
        downloadItem('big-001', DownloadStatus.done, packId: 'big'),
      ]),
      200 * _mb,
    );
    expect(
      remainingBytesOf(pack, [
        for (final n in [1, 2, 3])
          downloadItem('big-00$n', DownloadStatus.done, packId: 'big'),
      ]),
      isNull,
    );
    // A size the catalog does not give is not guessed.
    expect(remainingBytesOf(_reciter(null).pack('big')!, const []), isNull);
  });

  testWidgets('a large Download all shows its size and asks first', (
    tester,
  ) async {
    final actions = await pumpDownloadsScreen(
      tester,
      catalog: _reciter(100 * _mb),
    );
    expect(find.textContaining('300 MB to download'), findsOneWidget);

    await tester.tap(find.text('Download all'));
    await tester.pumpAndSettle();
    expect(find.text('Download 300 MB?'), findsOneWidget);
    expect(find.textContaining('3 surahs of Big Reciter'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(actions.calls, isEmpty);

    await tester.tap(find.text('Download all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download 300 MB'));
    await tester.pumpAndSettle();
    expect(actions.calls, ['downloadPack big']);
  });

  testWidgets('a small one starts at once', (tester) async {
    final actions = await pumpDownloadsScreen(tester, catalog: _reciter(_mb));
    expect(find.textContaining('3.0 MB to download'), findsOneWidget);
    await tester.tap(find.text('Download all'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(actions.calls, ['downloadPack big']);
  });

  testWidgets('each surah shows its size before it is downloaded', (
    tester,
  ) async {
    await pumpDownloadsScreen(tester, catalog: _reciter(2 * _mb));
    await tester.tap(find.text('Choose surahs'));
    await tester.pumpAndSettle();
    expect(find.text('Not downloaded · 2.0 MB'), findsNWidgets(3));
  });

  testWidgets('a link into Downloads lands on the shelf it asked for', (
    tester,
  ) async {
    await pumpDownloadsScreen(tester);
    final context = tester.element(find.byType(TabBar));
    final container = ProviderScope.containerOf(context);
    final tabs = container.read(downloadsTabsProvider);
    expect(DefaultTabController.of(context).index, 0);

    container.read(downloadsTabRequestProvider.notifier).state =
        DownloadsTab.hadith;
    await tester.pumpAndSettle();

    expect(
      DefaultTabController.of(context).index,
      tabs.indexOf(DownloadsTab.hadith),
    );
    expect(container.read(downloadsTabRequestProvider), isNull);
  });
}
