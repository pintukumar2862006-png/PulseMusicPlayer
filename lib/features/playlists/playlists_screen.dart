import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../core/widgets/song_actions.dart';
import '../../core/widgets/song_row.dart';
import '../../data/models.dart';
import '../../services/library_controller.dart';
import '../../services/playlists_controller.dart';
import '../../services/providers.dart';
import 'playlist_detail_screen.dart';

class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PulseColors c = context.colors;
    final PlaylistsController playlists = ref.watch(playlistsProvider);
    final LibraryController library = ref.watch(libraryProvider);

    final List<Playlist> items = playlists.playlists;
    final List<Song> favourites = library.favouriteSongs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Playlists'),
        actions: <Widget>[
          PulseIconButton(
            icon: Icons.favorite_border_rounded,
            color: c.textSecondary,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PlaylistDetailScreen(favourites: true),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: CustomScrollView(
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 18,
                crossAxisSpacing: 16,
                childAspectRatio: 0.8,
              ),
              delegate: SliverChildBuilderDelegate(
                (BuildContext context, int index) {
                  if (index == 0) {
                    return CollectionCard(
                      title: 'Favourites',
                      subtitle: songCountLabel(favourites.length),
                      artworkSong: favourites.isEmpty ? null : favourites.first,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              const PlaylistDetailScreen(favourites: true),
                        ),
                      ),
                    );
                  }
                  final Playlist playlist = items[index - 1];
                  final List<Song> songs = playlist.songIds
                      .map(library.byId)
                      .whereType<Song>()
                      .toList();
                  return GestureDetector(
                    onLongPress: () =>
                        _showPlaylistMenu(context, ref, playlist),
                    child: CollectionCard(
                      title: playlist.name,
                      subtitle: songCountLabel(songs.length),
                      artworkSong: songs.isEmpty ? null : songs.first,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              PlaylistDetailScreen(playlist: playlist),
                        ),
                      ),
                    ),
                  );
                },
                childCount: items.length + 1,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
              child: Column(
                children: <Widget>[
                  PulsePillButton(
                    label: 'NEW PLAYLIST',
                    icon: Icons.add_rounded,
                    expand: true,
                    height: 44,
                    onTap: () async {
                      final String? name =
                          await askForPlaylistName(context, ref);
                      if (name == null) return;
                      await playlists.create(name);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () async {
                      final Playlist? imported =
                          await playlists.importM3U(library.songs);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            imported == null
                                ? 'No playlist was imported.'
                                : 'Imported "${imported.name}"',
                          ),
                        ),
                      );
                    },
                    child: Text(
                      'Import a playlist (.m3u)',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12.5,
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showPlaylistMenu(
      BuildContext context, WidgetRef ref, Playlist playlist) async {
    final PlaylistsController playlists = ref.read(playlistsProvider);
    final LibraryController library = ref.read(libraryProvider);
    final List<Song> songs =
        playlist.songIds.map(library.byId).whereType<Song>().toList();

    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        final PulseColors c = sheetContext.colors;
        Widget row(IconData icon, String label, VoidCallback onTap,
            {Color? color}) {
          return ListTile(
            dense: true,
            leading: Icon(icon, size: 20, color: color ?? c.textSecondary),
            title: Text(
              label,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 13.5,
                color: color ?? c.textPrimary,
              ),
            ),
            onTap: () {
              Navigator.of(sheetContext).pop();
              onTap();
            },
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  playlist.name,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
              row(Icons.drive_file_rename_outline_rounded, 'Rename', () async {
                final String? name =
                    await askForPlaylistName(context, ref, initial: playlist.name);
                if (name == null) return;
                await playlists.rename(playlist.id, name);
              }),
              row(Icons.ios_share_rounded, 'Export as .m3u', () {
                playlists.shareM3U(playlist, songs);
              }),
              row(Icons.delete_outline_rounded, 'Delete playlist', () async {
                await playlists.remove(playlist.id);
              }, color: c.accent),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }
}
