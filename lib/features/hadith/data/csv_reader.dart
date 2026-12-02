/// Reads CSV (RFC 4180): comma-separated fields, optionally double-quoted,
/// with `""` for a quote inside a quoted field. Field text is returned
/// exactly as written (line breaks inside quoted fields included); only the
/// quoting is removed. Records end at CRLF or LF outside quotes.
///
/// Throws [FormatException] on an unterminated quoted field or text right
/// after a closing quote.
List<List<String>> readCsv(String input) {
  final records = <List<String>>[];
  var record = <String>[];
  final field = StringBuffer();
  var i = 0;
  final n = input.length;
  // Skip a UTF-8 byte order mark.
  if (n > 0 && input.codeUnitAt(0) == 0xFEFF) i = 1;
  var fieldStarted = false;

  void endField() {
    record.add(field.toString());
    field.clear();
    fieldStarted = false;
  }

  void endRecord() {
    endField();
    records.add(record);
    record = <String>[];
  }

  while (i < n) {
    final c = input.codeUnitAt(i);
    if (c == 0x22 && !fieldStarted && field.isEmpty) {
      // Quoted field.
      i++;
      final start = i;
      while (true) {
        if (i >= n) {
          throw FormatException('Unterminated quoted field', input, start - 1);
        }
        final q = input.codeUnitAt(i);
        if (q == 0x22) {
          if (i + 1 < n && input.codeUnitAt(i + 1) == 0x22) {
            field.write('"');
            i += 2;
            continue;
          }
          i++;
          break;
        }
        field.writeCharCode(q);
        i++;
      }
      fieldStarted = true;
      if (i < n) {
        final next = input.codeUnitAt(i);
        if (next != 0x2C && next != 0x0A && next != 0x0D) {
          throw FormatException('Text after a closing quote', input, i);
        }
      }
      continue;
    }
    if (c == 0x2C) {
      endField();
      i++;
    } else if (c == 0x0D || c == 0x0A) {
      endRecord();
      i += (c == 0x0D && i + 1 < n && input.codeUnitAt(i + 1) == 0x0A) ? 2 : 1;
    } else {
      field.writeCharCode(c);
      fieldStarted = true;
      i++;
    }
  }
  if (fieldStarted || field.isNotEmpty || record.isNotEmpty) endRecord();
  return records;
}
