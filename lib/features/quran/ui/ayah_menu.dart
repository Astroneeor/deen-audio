import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/ayah.dart';
import '../../../shared/widgets/context_menu.dart';
import '../providers/quran_providers.dart';

/// Right-click / long-press / Shift+F10 menu of one ayah in the reader:
/// play the recitation from it, bookmark it, copy it.
class AyahContextMenu extends ConsumerWidget {
  const AyahContextMenu({
    super.key,
    required this.ayah,
    required this.isBookmarked,
    required this.onPlayFrom,
    required this.child,
  });

  final Ayah ayah;
  final bool isBookmarked;

  /// Seeks the loaded recitation to this ayah; null when none is loaded.
  final VoidCallback? onPlayFrom;
  final Widget child;

  String get _reference => '(${ayah.surahNumber}:${ayah.ayahNumber})';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void copy(String text, String what) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      Clipboard.setData(ClipboardData(text: text));
      messenger?.showSnackBar(SnackBar(content: Text('$what copied')));
    }

    return ContextMenuRegion(
      actions: () => [
        ContextMenuAction(
          label: 'Play from this ayah',
          icon: Icons.play_arrow_rounded,
          onSelected: onPlayFrom,
        ),
        ContextMenuAction(
          label: isBookmarked ? 'Remove bookmark' : 'Bookmark ayah',
          icon: isBookmarked ? Icons.bookmark : Icons.bookmark_border,
          onSelected: () => ref
              .read(quranRepositoryProvider)
              .toggleBookmark(ayah.surahNumber, ayah.ayahNumber),
        ),
        ContextMenuAction(
          label: 'Copy ayah',
          icon: Icons.copy_rounded,
          dividerBefore: true,
          onSelected: () => copy('${ayah.arabicText} $_reference', 'Ayah'),
        ),
        if (ayah.translation != null)
          ContextMenuAction(
            label: 'Copy translation',
            icon: Icons.translate_rounded,
            onSelected: () =>
                copy('${ayah.translation} $_reference', 'Translation'),
          ),
      ],
      child: child,
    );
  }
}
