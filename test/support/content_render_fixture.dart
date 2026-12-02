import 'package:deen_audio/features/adhkar/data/adhkar_repository.dart';
import 'package:deen_audio/features/adhkar/providers/adhkar_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'fake_hadith.dart';

/// A few chapters of Hisn al-Muslim for the design renders (texts from the
/// bundled asset, chapters 27 and 28).
final contentRenderBook = HisnBook([
  for (final id in HisnBook.featuredIds)
    AdhkarChapter(
      id: id,
      title: switch (id) {
        27 => 'أذكار الصباح والمساء',
        28 => 'أذكار النوم',
        25 => 'الأذكار بعد السلام من الصلاة',
        1 => 'أذكار الاستيقاظ من النوم',
        96 => 'دعاء السفر',
        _ => 'دعاء الهم والحزن',
      },
      items: const [
        Dhikr(
          id: 1,
          arabic:
              '( الْحَمْدُ للَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا، '
              'وَإِلَيْهِ النُّشُورُ )',
          count: 1,
        ),
        Dhikr(
          id: 2,
          arabic: '(سُبْحَانَ اللَّهِ وَبِحَمْدِهِ)',
          count: 100,
        ),
      ],
    ),
]);

/// Overrides for the content screens (adhkar, hadith) in the renders.
List<Override> contentRenderOverrides({bool empty = false}) => [
  hisnBookProvider.overrideWith((ref) => contentRenderBook),
  ...hadithOverrides(empty: empty),
];
