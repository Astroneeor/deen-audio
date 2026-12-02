import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/track.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../providers/playlist_providers.dart';
import 'playlist_name_dialog.dart';

/// Asks which playlist [tracks] go to (or creates a new one) and appends
/// them there.
Future<void> showAddToPlaylistDialog(
  BuildContext context,
  List<Track> tracks,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final result = await showDialog<_Choice>(
    context: context,
    builder: (_) => const _AddToPlaylistDialog(),
  );
  if (result == null || !context.mounted) return;
  final container = ProviderScope.containerOf(context, listen: false);
  final repo = container.read(playlistRepositoryProvider);
  var id = result.id;
  var name = result.name;
  if (id == null) {
    final typed = await showPlaylistNameDialog(context, title: 'New playlist');
    if (typed == null) return;
    id = await repo.create(typed);
    name = typed.trim().isEmpty ? 'New playlist' : typed.trim();
  }
  await repo.addTracks(id, [for (final t in tracks) t.trackKey]);
  messenger?.showSnackBar(
    SnackBar(
      content: Text(
        tracks.length == 1
            ? 'Added ${tracks.single.title} to $name'
            : 'Added ${tracks.length} tracks to $name',
      ),
    ),
  );
}

/// A playlist picked in the dialog; a null [id] means "create a new one".
typedef _Choice = ({String? id, String name});

class _AddToPlaylistDialog extends ConsumerWidget {
  const _AddToPlaylistDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(playlistsProvider).valueOrNull ?? const [];
    final sk = context.sk;
    return SimpleDialog(
      title: const Text('Add to playlist'),
      children: [
        _Option(
          icon: Icons.add,
          label: 'New playlist…',
          color: sk.accentText,
          onTap: () => Navigator.pop<_Choice>(context, (id: null, name: '')),
        ),
        if (lists.isNotEmpty) Divider(color: sk.rule, height: 9),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320, minWidth: 300),
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final p in lists)
                _Option(
                  icon: Icons.queue_music_outlined,
                  label: p.name,
                  trailing: '${p.items.length}',
                  color: sk.text,
                  onTap: () =>
                      Navigator.pop<_Choice>(context, (id: p.id, name: p.name)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: SakinaShape.space3),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 14),
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: TextStyle(color: context.sk.textMuted, fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}
