import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../data/account_state.dart';
import '../providers/account_providers.dart';
import 'account_dialogs.dart';

/// Sign in with a code sent by email: step 1 asks for the address, step 2
/// for the code. No password and no browser. Closes once signed in.
Future<void> showSignInDialog(BuildContext context) => showDialog<void>(
      context: context,
      builder: (_) => const SignInDialog(),
    );

class SignInDialog extends ConsumerStatefulWidget {
  const SignInDialog({super.key});

  @override
  ConsumerState<SignInDialog> createState() => _SignInDialogState();
}

class _SignInDialogState extends ConsumerState<SignInDialog> {
  final _email = TextEditingController();
  final _code = TextEditingController();

  @override
  void initState() {
    super.initState();
    _email.text = ref.read(accountControllerProvider).email ?? '';
  }

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(accountControllerProvider);
    final ctrl = ref.read(accountControllerProvider.notifier);
    ref.listen(accountControllerProvider.select((s) => s.phase), (_, phase) {
      if (phase == AccountPhase.signedIn) Navigator.pop(context);
    });
    final codeStep = s.phase == AccountPhase.codeSent;

    void send() => s.busy ? null : ctrl.sendCode(_email.text);
    void verify() => s.busy ? null : ctrl.verifyCode(_code.text);

    return AlertDialog(
      title: Text(codeStep ? 'Enter your code' : 'Sign in'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              codeStep
                  ? 'We emailed a sign-in code to ${s.email}. Enter it '
                      'soon: it expires after a few minutes.'
                  : 'We will email you a one-time code. No password needed; '
                      'a new account is made the first time.',
              style: TextStyle(color: context.sk.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            if (!codeStep)
              TextField(
                key: const ValueKey('email'),
                controller: _email,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email'),
                onSubmitted: (_) => send(),
              )
            else
              TextField(
                key: const ValueKey('code'),
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                autofillHints: const [AutofillHints.oneTimeCode],
                style: const TextStyle(letterSpacing: 4, fontSize: 18),
                decoration: const InputDecoration(labelText: 'Code'),
                onSubmitted: (_) => verify(),
              ),
            const SizedBox(height: 12),
            Text(
              'Bookmarks, playlists, favourites, reading history and '
              'settings on this device are added to the account. Your '
              'prayer location stays on this device.',
              style: TextStyle(color: context.sk.textMuted, fontSize: 12),
            ),
            DialogError(s.error),
          ],
        ),
      ),
      actions: [
        if (codeStep)
          TextButton(
            onPressed: s.busy ? null : ctrl.cancelCode,
            child: const Text('Use another email'),
          )
        else
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        DialogPrimaryButton(
          label: codeStep
              ? (s.busy ? 'Signing in…' : 'Sign in')
              : (s.busy ? 'Sending…' : 'Email me a code'),
          onPressed: s.busy ? null : (codeStep ? verify : send),
        ),
      ],
    );
  }
}
