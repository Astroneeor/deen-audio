import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/compact/compact_bar_override.dart';
import '../../../shared/widgets/compact/compact_top_bar.dart';
import '../../../shared/widgets/route_mirror.dart';
import '../providers/adhkar_providers.dart';
import 'adhkar_chapter_list.dart';
import 'adhkar_list.dart';
import 'tasbih_counter.dart';

/// Adhkar: every chapter of Hisn al-Muslim on the left (daily ones first),
/// the open chapter's adhkar with a counter each on the right. In the
/// compact (phone) layout the chapters are one page and a chapter another
/// (`/adhkar/<chapter>`), with back to the list.
class AdhkarScreen extends ConsumerWidget {
  const AdhkarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = ref.read(adhkarPagesProvider);
    final Widget body;
    if (context.isCompact) {
      final onPage = ref.watch(adhkarPageOpenProvider);
      final chapter = onPage
          ? ref.watch(selectedChapterProvider).valueOrNull
          : null;
      final tasbih = CompactIconButton(
        tooltip: 'Open Tasbih Counter',
        icon: Icons.radio_button_unchecked_outlined,
        color: context.sk.accentText,
        onPressed: () => showTasbihCounter(context),
      );
      body = CompactTopBarOverride(
        route: AppRoutes.adhkar,
        spec: CompactBarSpec(
          id: (onPage, chapter?.id),
          title: 'Adhkar',
          // The chapter's Arabic title, whole (the bar wraps it).
          titleWidget: chapter == null
              ? null
              : Text(
                  chapter.title,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: SakinaType.arabic,
                    fontSize: SakinaType.lg,
                    fontWeight: FontWeight.w700,
                    color: context.sk.accentText,
                  ),
                ),
          onBack: onPage ? pages.close : null,
          actions: [tasbih],
        ),
        child: onPage ? const AdhkarChapterView() : const AdhkarChapterList(),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
            child: Row(
              children: [
                Expanded(child: Text('Adhkar', style: context.display(SakinaType.xl))),
                IconButton(
                  tooltip: 'Open Tasbih Counter',
                  icon: const Icon(Icons.radio_button_unchecked_outlined),
                  color: context.sk.accentText,
                  iconSize: 22,
                  onPressed: () => showTasbihCounter(context),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.sk.rule),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: box.maxWidth < 640 ? 200 : 280,
                    child: const AdhkarChapterList(),
                  ),
                  VerticalDivider(width: 1, color: context.sk.rule),
                  const Expanded(child: AdhkarChapterView()),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return RouteMirror(
      base: AppRoutes.adhkar,
      location: adhkarLocationProvider,
      onRoute: (page, uri, {required compact, required entering}) =>
          applyListRoute(
            page,
            compact: compact,
            entering: entering,
            location: () => ref.read(adhkarLocationProvider),
            open: pages.openPage,
            close: pages.close,
          ),
      child: body,
    );
  }
}
