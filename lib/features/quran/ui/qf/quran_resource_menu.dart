import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/content_pack.dart';
import '../../../../core/theme/sakina_tokens.dart';
import '../../../../shared/layout/compact_layout.dart';
import '../../../downloads/ui/open_downloads.dart';
import '../../data/qf/qf_content_sync.dart';
import '../../providers/qf_providers.dart';
import '../../providers/qf_reader_providers.dart';

/// What a reader menu entry does.
sealed class _Pick {
  const _Pick();
}

class _Translation extends _Pick {
  const _Translation(this.id);
  final int? id;
}

class _Words extends _Pick {
  const _Words(this.id);
  final int? id;
}

class _GetMore extends _Pick {
  const _GetMore();
}

/// Reader header button: pick the translation (bundled Saheeh International
/// or a Quran.com download) and the word-by-word set, or get more (only
/// where this build can fetch more: see `qfAvailableProvider`). Its
/// tooltip carries the Quran Foundation credit when their data is shown.
class QuranResourceMenu extends ConsumerWidget {
  const QuranResourceMenu({super.key});

  static const bundledName = 'Saheeh International';

  static int? _id(InstalledPack p) => QfContentSync.parsePackId(p.id)?.$2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final translation = ref.watch(activeTranslationProvider);
    final words = ref.watch(activeWordByWordProvider);
    final translations = ref.watch(qfInstalledProvider('quranTranslation'));
    final wordSets = ref.watch(qfInstalledProvider('wordByWord'));
    final usesQf = translation != null || words != null;
    final canGetMore = ref.watch(qfAvailableProvider);

    PopupMenuItem<_Pick> item(_Pick v, String label, bool on, {String? sub}) =>
        PopupMenuItem(
          value: v,
          child: Row(
            children: [
              Icon(
                on ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                size: 16,
                color: on ? sk.accentText : sk.textMuted,
              ),
              const SizedBox(width: SakinaShape.space2),
              Expanded(
                child: Text(
                  sub == null ? label : '$label · $sub',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );

    PopupMenuItem<_Pick> heading(String text) => PopupMenuItem(
      enabled: false,
      height: 28,
      child: Text(
        text,
        style: TextStyle(
          fontSize: SakinaType.xs,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
          color: sk.brassText,
        ),
      ),
    );

    return PopupMenuButton<_Pick>(
      tooltip: usesQf
          ? 'Translation: ${translation?.title ?? bundledName}\n'
                '${QfContentSync.credit}'
          : 'Translation: $bundledName',
      onSelected: (pick) => switch (pick) {
        _Translation(:final id) =>
          ref.read(translationChoiceProvider.notifier).set(id),
        _Words(:final id) =>
          ref.read(wordByWordChoiceProvider.notifier).set(id),
        _GetMore() => openDownloads(context, ref, DownloadsTab.quranCom),
      },
      itemBuilder: (_) => [
        heading('TRANSLATION'),
        item(
          const _Translation(null),
          bundledName,
          translation == null,
          sub: 'bundled',
        ),
        for (final p in translations)
          item(
            _Translation(_id(p)),
            p.title,
            p.id == translation?.id,
            sub: 'Quran.com',
          ),
        if (wordSets.isNotEmpty) ...[
          const PopupMenuDivider(),
          heading(
            context.isCompact ? 'WORD BY WORD (TAP)' : 'WORD BY WORD (HOVER)',
          ),
          item(const _Words(null), 'Off', words == null),
          for (final p in wordSets)
            item(_Words(_id(p)), p.title, p.id == words?.id),
        ],
        if (canGetMore) ...[
          const PopupMenuDivider(),
          const PopupMenuItem(
            value: _GetMore(),
            child: Text('Get translations and tafsir…'),
          ),
        ],
      ],
      icon: Icon(
        Icons.library_books_outlined,
        size: 18,
        color: usesQf ? sk.accentText : sk.textMuted,
      ),
    );
  }
}
