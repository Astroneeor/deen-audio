import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/playlist.dart';
import '../../../core/models/track.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../library/providers/favourite_providers.dart';
import '../providers/playlist_providers.dart';

/// Lets the user tick Library tracks (with a filter field) and appends them
/// to [playlist] in Library order.
Future<void> showAddTracksDialog(BuildContext context, Playlist playlist) =>
    showDialog<void>(
      context: context,
      builder: (_) => _AddTracksDialog(playlist: playlist),
    );

class _AddTracksDialog extends ConsumerStatefulWidget {
  const _AddTracksDialog({required this.playlist});

  final Playlist playlist;

  @override
  ConsumerState<_AddTracksDialog> createState() => _AddTracksDialogState();
}

class _AddTracksDialogState extends ConsumerState<_AddTracksDialog> {
  final _picked = <String>{};
  String _filter = '';

  bool _matches(Track t) {
    final f = _filter.trim().toLowerCase();
    return f.isEmpty ||
        t.title.toLowerCase().contains(f) ||
        (t.artist?.toLowerCase().contains(f) ?? false);
  }

  Future<void> _add(List<Track> library) async {
    final keys = [
      for (final t in library)
        if (_picked.contains(t.trackKey)) t.trackKey,
    ];
    Navigator.pop(context);
    await ref
        .read(playlistRepositoryProvider)
        .addTracks(widget.playlist.id, keys);
  }

  @override
  Widget build(BuildContext context) {
    final library = [
      for (final t
          in ref.watch(libraryTracksProvider).valueOrNull ?? const <Track>[])
        if (t.trackKey.isNotEmpty) t,
    ];
    final shown = library.where(_matches).toList();
    final sk = context.sk;
    return AlertDialog(
      title: Text('Add to ${widget.playlist.name}'),
      content: SizedBox(
        width: 460,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _filter = v),
              style: TextStyle(color: sk.text),
              decoration: const InputDecoration(
                labelText: 'Filter by title or artist',
                prefixIcon: Icon(Icons.search, size: 18),
              ),
            ),
            const SizedBox(height: SakinaShape.space3),
            Expanded(
              child: shown.isEmpty
                  ? Center(
                      child: Text(
                        library.isEmpty
                            ? 'Your Library is empty.'
                            : 'No tracks match.',
                        style: TextStyle(color: sk.textMuted),
                      ),
                    )
                  : ListView.builder(
                      itemCount: shown.length,
                      itemExtent: 52,
                      itemBuilder: (_, i) {
                        final t = shown[i];
                        return CheckboxListTile(
                          key: ValueKey(t.trackKey),
                          dense: true,
                          value: _picked.contains(t.trackKey),
                          onChanged: (on) => setState(
                            () => on == true
                                ? _picked.add(t.trackKey)
                                : _picked.remove(t.trackKey),
                          ),
                          title: Text(
                            t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: t.artist == null
                              ? null
                              : Text(t.artist!, maxLines: 1),
                          activeColor: sk.accentFill,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _picked.isEmpty ? null : () => _add(library),
          child: Text(_picked.isEmpty ? 'Add' : 'Add ${_picked.length}'),
        ),
      ],
    );
  }
}
