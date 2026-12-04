import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/sakina_tokens.dart';
import '../../../../shared/layout/compact_layout.dart';
import '../../../../shared/widgets/shimmer_box.dart';
import '../../data/qf/qf_content_sync.dart';
import '../../data/qf/qf_html.dart';
import '../../providers/qf_providers.dart';
import '../../providers/qf_reader_providers.dart';

/// The tafsir button on an ayah; only there once a tafsir is downloaded.
class AyahTafsirButton extends ConsumerWidget {
  const AyahTafsirButton({super.key, required this.surah, required this.ayah});

  final int surah, ayah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(activeTafsirProvider) == null) return const SizedBox.shrink();
    final size = context.isCompact ? compactTapTarget : 32.0;
    return IconButton(
      onPressed: () => showTafsirPanel(context, surah, ayah),
      icon: const Icon(Icons.menu_book_outlined),
      color: context.sk.textMuted,
      iconSize: 16,
      // Compact, like the bookmark beside it (keeps the ayah row tight);
      // a phone keeps the finger-sized one.
      visualDensity: context.isCompact
          ? VisualDensity.standard
          : VisualDensity.compact,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      padding: EdgeInsets.zero,
      tooltip: 'Tafsir',
    );
  }
}

/// Opens the tafsir of [surah]:[ayah] in a panel sliding in from the right
/// (Esc or the close button dismisses it).
Future<void> showTafsirPanel(BuildContext context, int surah, int ayah) =>
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close tafsir',
      barrierColor: Colors.black26,
      transitionDuration: SakinaShape.settle,
      pageBuilder: (_, __, ___) => Align(
        alignment: Alignment.centerRight,
        child: TafsirPanel(surah: surah, ayah: ayah),
      ),
      transitionBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween(
          begin: const Offset(0.3, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: SakinaShape.ease)),
        child: FadeTransition(opacity: anim, child: child),
      ),
    );

/// The tafsir side panel: edition picker, text and the required credit.
class TafsirPanel extends ConsumerWidget {
  const TafsirPanel({super.key, required this.surah, required this.ayah});

  final int surah, ayah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final active = ref.watch(activeTafsirProvider);
    final editions = ref.watch(qfInstalledProvider('tafsir'));
    final body = ref.watch(ayahTafsirProvider((surah, ayah)));
    return Material(
      color: sk.surface,
      elevation: 8,
      child: SizedBox(
        // The whole window on a phone.
        width: context.isCompact ? double.infinity : 460,
        height: double.infinity,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tafsir · $surah:$ayah',
                        style: TextStyle(
                          fontFamily: SakinaType.display,
                          fontSize: SakinaType.lg,
                          color: sk.text,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close),
                      color: sk.textMuted,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              if (editions.length > 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: DropdownButton<String>(
                    value: active?.id,
                    isExpanded: true,
                    items: [
                      for (final e in editions)
                        DropdownMenuItem(value: e.id, child: Text(e.title)),
                    ],
                    onChanged: (id) => ref
                        .read(tafsirChoiceProvider.notifier)
                        .set(
                          id == null ? null : QfContentSync.parsePackId(id)?.$2,
                        ),
                  ),
                ),
              Divider(height: 1, color: sk.rule),
              Expanded(
                child: switch (body) {
                  AsyncData(:final value) when value.isEmpty => Center(
                    child: Text(
                      'No tafsir for this ayah in this edition.',
                      style: TextStyle(color: sk.textMuted),
                    ),
                  ),
                  AsyncData(:final value) => ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      for (final t in value) _TafsirText(qfPlainText(t)),
                    ],
                  ),
                  AsyncError() => Center(
                    child: Text(
                      "This tafsir couldn't be read.",
                      style: TextStyle(color: sk.alertText),
                    ),
                  ),
                  _ => const Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      children: [
                        ShimmerBox(width: double.infinity, height: 14),
                        SizedBox(height: 10),
                        ShimmerBox(width: double.infinity, height: 14),
                        SizedBox(height: 10),
                        ShimmerBox(width: 240, height: 14),
                      ],
                    ),
                  ),
                },
              ),
              Divider(height: 1, color: sk.rule),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Text(
                  '${active?.title ?? ''}\n${QfContentSync.credit} '
                  '(quran.foundation)',
                  style: TextStyle(
                    fontSize: SakinaType.xs,
                    color: sk.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TafsirText extends StatelessWidget {
  const _TafsirText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final rtl = startsArabic(text);
    return Padding(
      padding: const EdgeInsets.only(bottom: SakinaShape.space4),
      child: SelectableText(
        text,
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        style: TextStyle(
          fontFamily: rtl ? SakinaType.arabic : null,
          fontSize: rtl ? SakinaType.md + 2 : SakinaType.sm,
          height: rtl ? SakinaType.leadingArabic : 1.6,
          color: context.sk.text,
        ),
      ),
    );
  }
}
