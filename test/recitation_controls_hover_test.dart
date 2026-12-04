// The reader's play button keeps its icon visible under the pointer.
import 'package:deen_audio/core/theme/app_theme.dart';
import 'package:deen_audio/features/recitation/providers/recitation_providers.dart';
import 'package:deen_audio/features/recitation/ui/recitation_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recitation_harness.dart';

void main() {
  testWidgets('hovering the play button does not paint over its icon', (
    tester,
  ) async {
    final h = RecitationHarness([]);
    addTearDown(h.dispose);
    await tester.runAsync(h.ready);
    expect(h.container.read(surahRecitationProvider).value, isNotNull);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          theme: AppTheme.manuscript,
          home: const Scaffold(body: Center(child: RecitationControls())),
        ),
      ),
    );
    await tester.pump();

    final button = find.descendant(
      of: find.byTooltip('Play recitation'),
      matching: find.byType(InkWell),
    );
    final hover = tester.widget<InkWell>(button).hoverColor;
    // The theme's own hover colour is an opaque surface; on this button
    // Material would paint it between the fill and... over the icon.
    expect(hover, isNotNull, reason: 'falls back to the opaque theme hover');
    expect(hover!.a, lessThan(0.5));
  });
}
