import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/compact/compact_bar_override.dart';
import '../../../shared/widgets/compact/compact_top_bar.dart';
import '../../../shared/widgets/route_mirror.dart';
import '../providers/playlist_providers.dart';
import 'playlist_actions.dart';
import 'playlist_detail.dart';
import 'playlist_list.dart';

export 'playlist_actions.dart';

/// Playlists: the user's playlists on the left, the open one on the right.
/// In the compact (phone) layout the list is one page and a playlist
/// another (`/playlists/<id>`), with back to the list.
class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(playlistsProvider);
    final open = ref.watch(openPlaylistProvider);
    final pages = ref.read(playlistPagesProvider);
    final sk = context.sk;
    final detail = open == null
        ? NoPlaylists(loading: lists.isLoading)
        : PlaylistDetail(key: ValueKey(open.id), playlist: open);

    final Widget body;
    if (context.isCompact) {
      final onPage = open != null && ref.watch(playlistPageOpenProvider);
      body = CompactTopBarOverride(
        route: AppRoutes.playlists,
        spec: onPage
            ? CompactBarSpec(
                id: (open.id, open.name),
                title: open.name,
                onBack: pages.close,
                actions: [PlaylistMoreMenu(playlist: open)],
              )
            : CompactBarSpec(
                id: 'playlists',
                title: 'Playlists',
                actions: [
                  CompactIconButton(
                    tooltip: 'New playlist',
                    icon: Icons.add,
                    color: sk.accentText,
                    onPressed: () => createPlaylist(context, ref),
                  ),
                ],
              ),
        // With no playlist at all, the invitation to make one.
        child: onPage || open == null ? detail : PlaylistList(lists: lists),
      );
    } else {
      body = Row(
        children: [
          SizedBox(
            width: 260,
            child: ColoredBox(
              color: sk.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 8, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Playlists', style: context.display(18)),
                        ),
                        IconButton(
                          tooltip: 'New playlist',
                          icon: const Icon(Icons.add, size: 20),
                          color: sk.accentText,
                          onPressed: () => createPlaylist(context, ref),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: sk.rule),
                  Expanded(
                    child: PlaylistList(lists: lists, selectedId: open?.id),
                  ),
                ],
              ),
            ),
          ),
          VerticalDivider(width: 1, color: sk.rule),
          Expanded(child: detail),
        ],
      );
    }

    return RouteMirror(
      base: AppRoutes.playlists,
      location: playlistsLocationProvider,
      onRoute: (page, uri, {required compact, required entering}) =>
          applyListRoute(
            page,
            compact: compact,
            entering: entering,
            location: () => ref.read(playlistsLocationProvider),
            open: pages.open,
            close: pages.close,
          ),
      child: body,
    );
  }
}
