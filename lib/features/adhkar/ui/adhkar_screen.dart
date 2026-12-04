import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';
import 'adhkar_chapter_list.dart';
import 'adhkar_list.dart';
import 'tasbih_counter.dart';

/// Adhkar: every chapter of Hisn al-Muslim on the left (daily ones first),
/// the open chapter's adhkar with a counter each on the right.
class AdhkarScreen extends StatelessWidget {
  const AdhkarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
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
}
