import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models.dart';
import '../../services/library_controller.dart';
import '../../services/platform_bridge.dart';
import '../../services/player_controller.dart';
import '../../services/playlists_controller.dart';
import '../../services/providers.dart';
import '../theme/pulse_colors.dart';
import '../utils/format.dart';
import 'motion.dart';
import 'pulse_widgets.dart';

/// Opens the three dot menu for a song.
Future<void> showSongActions(
  BuildContext context,
  WidgetRef ref,
  Song song, {
  Offset? origin,
}) async {
  final PlayerController player = ref.read(playerProvider);
  final LibraryController library = ref.read(libraryProvider);

  Widget buildSheet(BuildContext sheetContext) {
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
              fontWeight: FontWeight.w500,
              color: color ?? c.textPrimary,
            ),
          ),
          onTap: () {
            Navigator.of(sheetContext).pop();
            onTap();
          },
        );
      }

      final bool favourite = library.isFavourite(song.id);

      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(height: 14),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
              child: Row(
                children: <Widget>[
                  PulseArtwork(song: song, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 16),
            row(Icons.queue_play_next_rounded, 'Play next', () {
              player.playNext(song);
            }),
            row(Icons.playlist_add_rounded, 'Add to queue', () {
              player.addToQueue(song);
            }),
            row(Icons.playlist_add_check_rounded, 'Add to playlist', () {
              showPlaylistPicker(context, ref, song);
            }),
            row(
              favourite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              favourite ? 'Remove from favourites' : 'Add to favourites',
              () => library.toggleFavourite(song.id),
              color: favourite ? c.accent : null,
            ),
            row(Icons.info_outline_rounded, 'Song info', () {
              showSongInfo(context, song);
            }),
            row(Icons.share_rounded, 'Share file', () async {
              final String? path = song.path;
              if (path == null || path.isEmpty) return;
              try {
                await SharePlus.instance.share(
                  ShareParams(
                    files: <XFile>[XFile(path)],
                    subject: song.title,
                  ),
                );
              } catch (error) {
                // Sharing is optional; ignore a cancelled share.
              }
            }),
            row(Icons.delete_outline_rounded, 'Delete from device', () async {
              final bool deleted = await PulsePlatform.deleteSongs(<String>[
                song.uri.isNotEmpty
                    ? song.uri
                    : 'content://media/external/audio/media/${song.id}',
              ]);
              if (deleted) {
                library.removeSong(song.id);
              }
            }, color: c.accent),
            const SizedBox(height: 8),
          ],
        ),
      );
  }

  // Opens from the point that was tapped when we know it.
  if (origin != null) {
    await showOriginMenu<void>(
      context: context,
      origin: origin,
      builder: (BuildContext dialogContext) {
        final PulseColors c = dialogContext.colors;
        return Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            color: c.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            clipBehavior: Clip.antiAlias,
            child: buildSheet(dialogContext),
          ),
        );
      },
    );
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    builder: buildSheet,
  );
}

/// Lets the user pick a playlist (or create a new one) for [song].
Future<void> showPlaylistPicker(
    BuildContext context, WidgetRef ref, Song song) async {
  final PlaylistsController playlists = ref.read(playlistsProvider);

  await showModalBottomSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) {
      final PulseColors c = sheetContext.colors;
      final List<Playlist> items = playlists.playlists;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Text(
                'Add to playlist',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
            ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Text(
                  'No playlists yet. Create one to add this song.',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 12.5,
                    color: c.textSecondary,
                  ),
                ),
              ),
            ...items.map(
              (Playlist playlist) => ListTile(
                dense: true,
                leading: Icon(Icons.queue_music_rounded,
                    size: 20, color: c.textSecondary),
                title: Text(
                  playlist.name,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 13.5,
                    color: c.textPrimary,
                  ),
                ),
                subtitle: Text(
                  songCountLabel(playlist.songIds.length),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 11.5,
                    color: c.textSecondary,
                  ),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  playlists.addSongs(playlist.id, <int>[song.id]);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
              child: PulsePillButton(
                label: 'NEW PLAYLIST',
                icon: Icons.add_rounded,
                expand: true,
                height: 42,
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  final String? name =
                      await askForPlaylistName(context, ref);
                  if (name == null) return;
                  await playlists.create(name, songIds: <int>[song.id]);
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Simple text dialog that returns the playlist name.
Future<String?> askForPlaylistName(
  BuildContext context,
  WidgetRef ref, {
  String initial = '',
}) {
  final TextEditingController controller =
      TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (BuildContext dialogContext) {
      final PulseColors c = dialogContext.colors;
      return AlertDialog(
        title: Text(
          initial.isEmpty ? 'New playlist' : 'Rename playlist',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: c.textPrimary,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 14,
            color: c.textPrimary,
          ),
          decoration: const InputDecoration(hintText: 'Playlist name'),
          onSubmitted: (String value) =>
              Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 13,
                color: c.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(
              'Save',
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.accent,
              ),
            ),
          ),
        ],
      );
    },
  );
}

Future<void> showSongInfo(BuildContext context, Song song) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      final PulseColors c = dialogContext.colors;
      Widget line(String label, String value) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 78,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 11.5,
                      color: c.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 12.5,
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          );

      final double mb = song.size / (1024 * 1024);
      return AlertDialog(
        title: Text(
          'Song info',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: c.textPrimary,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              line('Title', song.title),
              line('Artist', song.artist),
              line('Album', song.album),
              line('Format', song.formatLabel),
              line('Duration', formatDurationMs(song.durationMs)),
              line('Size', '${mb.toStringAsFixed(2)} MB'),
              line('Folder', song.folder),
              line('Path', song.path ?? song.uri),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Close',
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.accent,
              ),
            ),
          ),
        ],
      );
    },
  );
}
