import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';

/// Asks before deleting the account. True to go ahead.
Future<bool> confirmDeleteAccount(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete your account?'),
      content: const SizedBox(
        width: 380,
        child: Text(
          'Your account and everything synced to your server (bookmarks, '
          'playlists, settings, favourites and reading history) will be '
          'deleted for good. Everything on this device stays, and the app '
          'keeps working without an account.',
        ),
      ),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: context.sk.alertText),
          child: const Text('Delete account'),
        ),
      ],
    ),
  );
  return ok == true;
}

/// A dialog's error line (terracotta), or nothing.
class DialogError extends StatelessWidget {
  const DialogError(this.text, {super.key});
  final String? text;

  @override
  Widget build(BuildContext context) {
    final t = text;
    if (t == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(t, style: TextStyle(color: context.sk.alertText, fontSize: 12)),
    );
  }
}

/// The filled primary button used in the account dialogs.
class DialogPrimaryButton extends StatelessWidget {
  const DialogPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: context.sk.accentFill,
          foregroundColor: context.sk.onAccent,
          textStyle: const TextStyle(
            fontFamily: SakinaType.text,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: Text(label),
      );
}
