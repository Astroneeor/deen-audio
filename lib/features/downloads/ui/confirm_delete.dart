import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';

/// Asks before deleting downloads: [title] and [message], Cancel / Delete.
/// True only when the user chose Delete.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: context.sk.alertText),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return ok == true;
}
