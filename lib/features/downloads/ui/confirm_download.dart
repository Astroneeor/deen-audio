import 'package:flutter/material.dart';

/// Asks before a large "Download all": names [what] ("114 surahs") of
/// [title] and the total [size] ("1.6 GB"). True only when the user chose
/// to download.
Future<bool> confirmDownloadAll(
  BuildContext context, {
  required String title,
  required String what,
  required String size,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Download $size?'),
      content: Text(
        'This downloads $what of $title, $size in all, and keeps them on '
        'this device. You can pause or delete them at any time. For a few '
        'surahs only, choose them instead; recitation also plays without '
        'downloading.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text('Download $size'),
        ),
      ],
    ),
  );
  return ok == true;
}
