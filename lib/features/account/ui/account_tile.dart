import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_service.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../data/account_labels.dart';
import '../data/account_state.dart';
import '../providers/account_providers.dart';
import 'account_dialogs.dart';
import 'advanced_server.dart';
import 'server_dialog.dart';
import 'sign_in_dialog.dart';

/// Settings → Account: optional sign-in and sync. Shows what is going on
/// and offers the next step; the work is in AccountController. With a
/// server built in, a signed-out user sees only "Sign in" (email, then a
/// code); the server address and key are under "Advanced: use my own
/// server".
class AccountTile extends ConsumerWidget {
  const AccountTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(accountControllerProvider);
    final ctrl = ref.read(accountControllerProvider.notifier);
    final now = ref.watch(accountClockProvider)();
    final builtIn = ref.watch(builtInSyncServerProvider);
    final usesBuiltIn = builtIn.isConfigured &&
        SyncServerConfig.normalise(s.serverUrl) ==
            SyncServerConfig.normalise(builtIn.url);
    final signedOut = s.phase == AccountPhase.signedOut ||
        s.phase == AccountPhase.codeSent;

    final (IconData icon, String title, String subtitle) = switch (s.phase) {
      AccountPhase.loading => (Icons.cloud_outlined, 'Account & sync', ' '),
      AccountPhase.noServer => (
          Icons.cloud_off_outlined,
          'Account & sync',
          'Optional. Everything stays on this device. Keeping bookmarks, '
              'playlists and settings in step across devices needs a sync '
              'server, which this version does not come with.',
        ),
      AccountPhase.signedOut || AccountPhase.codeSent => (
          Icons.cloud_outlined,
          'Not signed in',
          usesBuiltIn
              ? 'Optional. Sign in with your email to keep bookmarks, '
                  'playlists and settings in step across your devices. '
                  'Everything stays on this device until you do.'
              : 'Server ${serverHost(s.serverUrl)} · everything stays on this '
                  'device until you sign in.',
        ),
      AccountPhase.signedIn => (
          _statusIcon(s.syncStatus),
          s.email ?? 'Signed in',
          syncLine(s, now),
        ),
    };

    final buttons = <Widget>[
      if (signedOut) _Action('Sign in', () => showSignInDialog(context)),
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
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _summary(context, s, icon, title, subtitle, buttons),
        if (s.phase == AccountPhase.noServer || signedOut)
          AdvancedServer(hasServer: signedOut && !usesBuiltIn),
      ]),
    );
  }

  Widget _summary(BuildContext context, AccountState s, IconData icon,
      String title, String subtitle, List<Widget> buttons) {
    return Row(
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
  const _Action(this.label, this.onPressed);
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: context.sk.accentText,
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
        const PopupMenuItem(
            value: _MenuItem.server,
            child: Text('Advanced: use my own server…')),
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
