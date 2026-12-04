import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../data/account_state.dart';
import '../data/server_url_policy.dart';
import '../providers/account_providers.dart';
import 'account_dialogs.dart';

/// Lets the user point the app at their self-hosted Supabase: its address
/// and anon key. The server is checked before anything is saved.
Future<void> showServerDialog(BuildContext context) => showDialog<void>(
      context: context,
      builder: (_) => const ServerDialog(),
    );

class ServerDialog extends ConsumerStatefulWidget {
  const ServerDialog({super.key});

  @override
  ConsumerState<ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends ConsumerState<ServerDialog> {
  late final TextEditingController _url;
  final _key = TextEditingController();
  bool _submitted = false;
  bool _lanConfirmed = false;

  @override
  void initState() {
    super.initState();
    final current = ref.read(accountControllerProvider).serverUrl;
    _url = TextEditingController(
        text: current.isEmpty ? SyncServerConfig.defaults.url : current);
  }

  @override
  void dispose() {
    _url.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final ctrl = ref.read(accountControllerProvider.notifier);
    await ctrl.saveServer(_url.text, _key.text,
        lanConfirmed: _lanConfirmed && _isLanHttp);
    if (!mounted) return;
    if (ref.read(accountControllerProvider).error == null) {
      Navigator.pop(context);
    }
  }

  /// The typed address is plain http to a private-network address.
  bool get _isLanHttp =>
      classifyServerUrl(_url.text) == ServerTransport.ownNetwork;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(accountControllerProvider);
    final signedIn = s.phase == AccountPhase.signedIn;
    return AlertDialog(
      title: const Text('Sync server'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your own Supabase server (for example on Coolify). Find the '
              'address and the anon key in its settings; see server/README.md.',
              style: TextStyle(color: context.sk.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _url,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Server address',
                hintText: 'https://sync.example.org',
              ),
              // The confirmation is for one address: typing another asks again.
              onChanged: (_) => setState(() => _lanConfirmed = false),
            ),
            if (_isLanHttp)
              CheckboxListTile(
                key: const ValueKey('lan-confirm'),
                value: _lanConfirmed,
                onChanged: (v) => setState(() => _lanConfirmed = v ?? false),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'This server is on my own network. The connection is not '
                  'encrypted (http): anyone on this network could read my '
                  'sign-in code and synced data.',
                  style: TextStyle(color: context.sk.brassText, fontSize: 12),
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _key,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Anon key'),
              onSubmitted: (_) => s.busy ? null : _save(),
            ),
            if (signedIn)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Saving signs you out of the current server.',
                  style: TextStyle(color: context.sk.brassText, fontSize: 12),
                ),
              ),
            DialogError(_submitted ? s.error : null),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        DialogPrimaryButton(
          label: s.busy ? 'Checking…' : 'Check and save',
          onPressed: s.busy ? null : _save,
        ),
      ],
    );
  }
}
