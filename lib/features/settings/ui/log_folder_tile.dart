import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_log.dart';
import '../../../core/theme/sakina_tokens.dart';

/// Settings → About row for the diagnostic log: says what it is and opens
/// its folder, so the file can be attached to a bug report. If the file
/// manager cannot be started, the folder path is copied instead.
///
/// Only shown when a log file is being written (see [AppLog.folder]).
class LogFolderTile extends ConsumerWidget {
  const LogFolderTile({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, String folder) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final opened = await ref.read(openLogFolderProvider)(folder);
    if (opened) return;
    await Clipboard.setData(ClipboardData(text: folder));
    messenger?.showSnackBar(
      SnackBar(content: Text('Could not open the folder. Path copied: $folder')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folder = ref.watch(appLogProvider).folder;
    if (folder == null) return const SizedBox.shrink();
    final sk = context.sk;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Diagnostic log',
                  style: TextStyle(color: sk.textMuted, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  'Startup steps and errors, at most 1 MB. No account '
                  'details. Attach deen_audio.log when reporting a problem.',
                  style: TextStyle(color: sk.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          TextButton(
            onPressed: () => _open(context, ref, folder),
            child: const Text('Open log folder'),
          ),
        ],
      ),
    );
  }
}
