// The Quran face (Amiri Quran) hangs its tails far under the line. Where a
// surah's Arabic name sits right above a Latin line, it needs the face's own
// line height: with the theme's (1.45) the tails were drawn over the line
// below, in the desktop reader header and in the surah list rows.
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/features/quran/ui/ayah_reader_header.dart';
import 'package:deen_audio/features/quran/ui/surah_list.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_render_harness.dart';

const _fatiha = 'ٱلْفَاتِحَة';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The real faces: the test font has no tails to make room for.
  setUpAll(loadAppFonts);

  /// The Arabic name's paragraph under [of], with its font size.
  (RenderParagraph, double) name(WidgetTester tester, Type of) {
    final p = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.byType(of), matching: find.text(_fatiha)).first,
    );
    return (p, p.text.style!.fontSize!);
  }

  for (final size in const [Size(1200, 760), Size(390, 844)]) {
    testWidgets('the surah name has room for its tails at '
        '${size.width.round()} px', (tester) async {
      await renderApp(
        tester,
        'arabic name room',
        AppRoutes.quran,
        theme: 'night',
        size: size,
      );
      final (row, rowSize) = name(tester, SurahList);
      // The face's own line is about 2.4 em; the theme's was 1.45.
      expect(row.size.height, greaterThan(rowSize * 1.9));
      // And the row still holds both lines.
      expect(tester.takeException(), isNull);
      if (size.width >= 600) {
        final (head, headSize) = name(tester, AyahReaderHeader);
        expect(head.size.height, greaterThan(headSize * 1.9));
      }
    });
  }
}
