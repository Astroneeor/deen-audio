import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';
import 'server_dialog.dart';

/// "Advanced: use my own server": a closed line under the Account tile.
/// Opened, it says what a sync server is and leads to the address and key
/// fields (ServerDialog). Someone who only wants to sign in never sees
/// those fields.
class AdvancedServer extends StatefulWidget {
  const AdvancedServer({super.key, required this.hasServer});

  /// A server of the user's own is already set (the button then changes
  /// it instead of setting one up).
  final bool hasServer;

  @override
  State<AdvancedServer> createState() => _AdvancedServerState();
}

class _AdvancedServerState extends State<AdvancedServer> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final muted = TextStyle(color: sk.textMuted, fontSize: 12);
    return Padding(
      padding: const EdgeInsets.only(left: 30, top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              borderRadius: SakinaShape.radius,
              child: Container(
                // Small text, but tall enough to tap on a phone.
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _open ? Icons.expand_less : Icons.expand_more,
                      size: 16,
                      color: sk.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text('Advanced: use my own server', style: muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_open) ...[
            const SizedBox(height: 4),
            Text(
              'Deen Audio can sync through a Supabase server that you run '
              'yourself. You need its address and its anon key.',
              style: muted,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => showServerDialog(context),
                style: TextButton.styleFrom(
                  foregroundColor: sk.text,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  textStyle: const TextStyle(
                    fontFamily: SakinaType.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: Text(
                  widget.hasServer ? 'Change server' : 'Set up server',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
