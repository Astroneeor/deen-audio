// The bundled fonts (the only ones the web app can count on) have no
// arrows, mathematical operators, technical symbols, shapes or dingbats:
// such a character shows as an empty box on a phone. The app's text uses
// icons or plain words instead ("Cmd K", "-10%", an infinity icon).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Arrows up to dingbats (U+2190 to U+27BF), which covers the arrows, the
/// minus sign, the infinity sign, the vertical ellipsis, the Mac command
/// key sign, the play and pause signs and the check marks.
final _noGlyph = RegExp('[←-➿]');

void main() {
  test('no text in lib/ uses a character the bundled fonts lack', () {
    final found = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'));
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        // Comments may use them; what follows "//" is never shown.
        final code = lines[i].split('//').first;
        for (final m in _noGlyph.allMatches(code)) {
          final hex = m[0]!.runes.first.toRadixString(16).toUpperCase();
          found.add('${file.path}:${i + 1} U+$hex');
        }
      }
    }
    expect(found, isEmpty, reason: found.join('\n'));
  });
}
