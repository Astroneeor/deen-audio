import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_service.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../data/account_labels.dart';
import '../data/account_state.dart';
import '../providers/account_providers.dart';
import 'account_dialogs.dart';
import 'server_dialog.dart';
import 'sign_in_dialog.dart';

/// Settings → Account: optional sign-in and sync with the owner's own
/// server. Shows what is going on and offers the next step; the work is in
/// AccountController.
class AccountTile extends ConsumerWidget {
  const AccountTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(accountControllerProvider);
    final ctrl = ref.read(accountControllerProvider.notifier);
    final now = ref.watch(accountClockProvider)();

    final (IconData icon, String title, String subtitle) = switch (s.phase) {
      AccountPhase.loading => (Icons.cloud_outlined, 'Account & sync', ' '),
      AccountPhase.noServer => (
          Icons.cloud_off_outlined,
          'Account & sync',
          'Optional. Keep bookmarks, playlists and settings in step across '
              'devices through your own server.',
        ),
      AccountPhase.signedOut || AccountPhase.codeSent => (
          Icons.cloud_outlined,
          'Not signed in',
          'Server ${serverHost(s.serverUrl)} · everything stays on this '
              'device until you sign in.',
        ),
      AccountPhase.signedIn => (
          _statusIcon(s.syncStatus),
          s.email ?? 'Signed in',
          syncLine(s, now),
        ),
    };

    final buttons = <Widget>[
      if (s.phase == AccountPhase.noServer)
        _Action('Set up server', () => showServerDialog(context)),
      if (s.phase == AccountPhase.signedOut ||
          s.phase == AccountPhase.codeSent) ...[
        _Action('Server', () => showServerDialog(context), subtle: true),
        _Action('Sign in', () => showSignInDialog(context)),
      ],
      if (s.phase == AccountPhase.signedIn) ...[
        _Action(
          'Sync now',
          s.syncStatus == SyncStatus.syncing || s.busy ? null : ctrl.syncNow,
        ),
        _AccountMenu(enabled: !s.busy),
      ],
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: [
          Icon(icon, color: context.sk.textMuted, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title,
                    style: TextStyle(color: context.sk.text, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(subtitle,
                    style:
                        TextStyle(color: context.sk.textMuted, fontSize: 11)),
                if (s.error != null && s.phase != AccountPhase.codeSent)
                  _Note(s.error!, error: true),
                if (s.notice != null) _Note(s.notice!),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ...buttons,
        ],
      ),
    );
  }

  static IconData _statusIcon(SyncStatus s) => switch (s) {
        SyncStatus.syncing => Icons.cloud_sync_outlined,
        SyncStatus.offline => Icons.cloud_off_outlined,
        SyncStatus.error || SyncStatus.refused => Icons.error_outline,
        _ => Icons.cloud_done_outlined,
      };
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.error = false});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          text,
          style: TextStyle(
            color: error ? context.sk.alertText : context.sk.brassText,
            fontSize: 11,
          ),
        ),
      );
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.onPressed, {this.subtle = false});
  final String label;
  final VoidCallback? onPressed;
  final bool subtle;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor:
              subtle ? context.sk.textMuted : context.sk.accentText,
          textStyle: const TextStyle(
            fontFamily: SakinaType.text,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        child: Text(label),
      );
}

enum _MenuItem { server, signOut, delete }

class _AccountMenu extends ConsumerWidget {
  const _AccountMenu({required this.enabled});
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(accountControllerProvider.notifier);
    return PopupMenuButton<_MenuItem>(
      enabled: enabled,
      tooltip: 'Account options',
      icon: Icon(Icons.more_horiz, color: context.sk.textMuted, size: 20),
      onSelected: (item) async {
        switch (item) {
          case _MenuItem.server:
            await showServerDialog(context);
          case _MenuItem.signOut:
            await ctrl.signOut();
          case _MenuItem.delete:
            if (await confirmDeleteAccount(context)) await ctrl.deleteAccount();
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: _MenuItem.server, child: Text('Server…')),
        const PopupMenuItem(value: _MenuItem.signOut, child: Text('Sign out')),
        PopupMenuItem(
          value: _MenuItem.delete,
          child: Text('Delete account…',
              style: TextStyle(color: context.sk.alertText)),
        ),
      ],
    );
  }
}
