// Dialogs on a phone: nearly the window's width, and with the on-screen
// keyboard up their text field stays above it. A desktop window keeps the
// dialog as it was.
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/shared/layout/compact_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_render_harness.dart';
import 'support/phone_harness.dart';

/// The dialog's own surface (the Dialog widget is the whole window).
final _surface = find
    .descendant(of: find.byType(Dialog), matching: find.byType(Material))
    .first;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('phone: the name dialog is full width and above the keyboard', (
    tester,
  ) async {
    const size = Size(320, 568);
    const keyboard = 260.0;
    final errors = await layoutErrorsOf((e) async {
      await pumpPhone(tester, AppRoutes.playlists, theme: 'night', size: size);
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.resetViewInsets);
      await tester.tap(find.byTooltip('New playlist'));
      await settle(tester);
    });
    expect(errors, isEmpty);
    final dialog = tester.getRect(_surface);
    expect(dialog.left, compactDialogInset);
    expect(dialog.right, size.width - compactDialogInset);
    final field = tester.getRect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
    );
    expect(field.bottom, lessThanOrEqualTo(size.height - keyboard));
    expect(
      tester.getRect(find.text('Create')).bottom,
      lessThanOrEqualTo(size.height - keyboard),
    );
  });

  testWidgets('desktop: the name dialog keeps its own width', (tester) async {
    await renderApp(tester, 'dialog', AppRoutes.playlists, theme: 'night');
    await tester.tap(find.byTooltip('New playlist'));
    await settle(tester);
    // 340 px of content and the dialog's 24 px padding on each side.
    expect(tester.getRect(_surface).width, 388);
  });
}
