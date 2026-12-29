import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../core/widgets/song_row.dart';
import '../../core/widgets/song_actions.dart';
import '../../data/models.dart';
import '../../services/library_controller.dart';
import '../../services/player_controller.dart';
import '../../services/playlists_controller.dart';
import '../../services/providers.dart';

/// Shows one playlist. When [favourites] is true it shows the Favourites list.
class PlaylistDetailScreen extends ConsumerStatefulWidget {
  const PlaylistDetailScreen({
    super.key,
    this.playlist,
    this.favourites = false,
  });

  final Playlist? playlist;
  final bool favourites;

  @override
  ConsumerState<PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen> {
  Future<void> _rename() async {
    final Playlist? playlist = widget.playlist;
    if (playlist == null) return;
    final String? name =
        await askForPlaylistName(context, ref, initial: playlist.name);
    if (name == null) return;
    await ref.read(playlistsProvider).rename(playlist.id, name);
  }

  Future<void> _delete() async {
    final Playlist? playlist = widget.playlist;
    if (playlist == null) return;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final PulseColors c = dialogContext.colors;
        return AlertDialog(
          title: Text(
            'Delete playlist?',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '"${playlist.name}" will be removed. Your songs stay on the phone.',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 13,
                  height: 1.5,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              // Hold the button for a moment to delete.
              HoldToConfirmButton(
                label: 'HOLD TO DELETE',
                height: 44,
                onConfirmed: () => Navigator.of(dialogContext).pop(true),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 13,
                  color: c.textSecondary,
                ),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    await ref.read(playlistsProvider).remove(playlist.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final LibraryController library = ref.watch(libraryProvider);
    final PlaylistsController playlists = ref.watch(playlistsProvider);
    final PlayerController player = ref.watch(playerProvider);

    final Playlist? playlist = widget.favourites
        ? null
        : playlists.byId(widget.playlist?.id ?? '');
    final String title = widget.favourites
        ? 'Favourites'
        : (playlist?.name ?? widget.playlist?.name ?? 'Playlist');

    final List<Song> songs = widget.favourites
        ? library.favouriteSongs
        : (playlist?.songIds ?? const <int>[])
            .map(library.byId)
            .whereType<Song>()
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: <Widget>[
          if (!widget.favourites && playlist != null) ...<Widget>[
            PulseIconButton(
              icon: Icons.ios_share_rounded,
              color: c.textSecondary,
              onTap: () => playlists.shareM3U(playlist, songs),
            ),
            PulseIconButton(
              icon: Icons.edit_outlined,
              color: c.textSecondary,
              onTap: _rename,
            ),
            PulseIconButton(
              icon: Icons.delete_outline_rounded,
              color: c.textSecondary,
              onTap: _delete,
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
      body: songs.isEmpty
          ? PulseEmptyState(
              icon: Icons.queue_music_rounded,
              title: widget.favourites
                  ? 'No favourites yet'
                  : 'This playlist is empty',
              message: widget.favourites
                  ? 'Tap the heart on any song to save it here.'
                  : 'Add songs from the three dot menu in your library.',
            )
          : Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: PulsePillButton(
                          label: 'PLAY ALL',
                          icon: Icons.play_arrow_rounded,
                          height: 42,
                          expand: true,
                          onTap: () => player.playAll(songs),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PulsePillButton(
                          label: 'SHUFFLE',
                          icon: Icons.shuffle_rounded,
                          height: 42,
                          expand: true,
                          onTap: () => player.shufflePlay(songs),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                  child: Row(
                    children: <Widget>[
                      Text(
                        songCountLabel(songs.length),
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: widget.favourites
                      ? ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          itemCount: songs.length,
                          itemBuilder: (BuildContext context, int index) {
                            final Song song = songs[index];
                            return SongRow(
                              song: song,
                              selected: player.current?.id == song.id,
                              onTap: () => player.playSong(song, songs),
                            );
                          },
                        )
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          itemCount: songs.length,
                          onReorder: (int oldIndex, int newIndex) {
                            playlists.reorder(playlist!.id, oldIndex, newIndex);
                          },
                          itemBuilder: (BuildContext context, int index) {
                            final Song song = songs[index];
                            return Dismissible(
                              key: ValueKey<String>('${song.id}-$index'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 22),
                                decoration: BoxDecoration(
                                  color: c.accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(Icons.delete_outline_rounded,
                                    color: c.accent),
                              ),
                              onDismissed: (_) {
                                playlists.removeSongAt(playlist!.id, index);
                              },
                              child: SongRow(
                                song: song,
                                showMenu: false,
                                selected: player.current?.id == song.id,
                                onTap: () => player.playSong(song, songs),
                                trailing: ReorderableDragStartListener(
                                  index: index,
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Icon(
                                      Icons.drag_handle_rounded,
                                      size: 20,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
