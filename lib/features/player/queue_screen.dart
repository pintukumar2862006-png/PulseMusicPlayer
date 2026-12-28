import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../core/widgets/song_actions.dart';
import '../../data/models.dart';
import '../../services/player_controller.dart';
import '../../services/playlists_controller.dart';
import '../../services/providers.dart';

class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PulseColors c = context.colors;
    final PlayerController player = ref.watch(playerProvider);
    final List<Song> queue = player.queue;
    final int currentIndex = player.queueIndex;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Up next'),
        actions: <Widget>[
          PulseIconButton(
            icon: Icons.shuffle_rounded,
            color: player.shuffleEnabled ? c.accent : c.textSecondary,
            onTap: player.toggleShuffle,
          ),
          PulseIconButton(
            icon: Icons.close_rounded,
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: queue.isEmpty
          ? const PulseEmptyState(
              icon: Icons.queue_music_rounded,
              title: 'The queue is empty',
              message: 'Pick a song and it will show up here.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                  child: Text(
                    'Next in queue · drag to reorder',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: c.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: queue.length,
                    onReorder: (int oldIndex, int newIndex) {
                      int target = newIndex;
                      if (target > oldIndex) target -= 1;
                      player.moveInQueue(oldIndex, target);
                    },
                    proxyDecorator: (Widget child, int index, Animation<double> animation) {
                      return Material(color: Colors.transparent, child: child);
                    },
                    itemBuilder: (BuildContext context, int index) {
                      final Song song = queue[index];
                      final bool isCurrent = index == currentIndex;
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
                        onDismissed: (DismissDirection direction) {
                          player.removeFromQueue(index);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Removed ${song.title}'),
                              action: SnackBarAction(
                                label: 'Undo',
                                textColor: c.accent,
                                onPressed: () =>
                                    player.insertIntoQueue(index, song),
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: <Widget>[
                              PulseArtwork(song: song, size: 46, radius: 12),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Text(
                                      song.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Montserrat',
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: isCurrent
                                            ? c.accent
                                            : c.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      isCurrent
                                          ? 'Playing · ${song.artist}'
                                          : song.artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Montserrat',
                                        fontSize: 11.5,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isCurrent)
                                Icon(Icons.graphic_eq_rounded,
                                    size: 18, color: c.accent),
                              PulseIconButton(
                                icon: Icons.more_vert_rounded,
                                size: 32,
                                iconSize: 18,
                                color: c.textSecondary,
                                onTap: () => showSongActions(
                                  context,
                                  ref,
                                  song,
                                  inQueue: true,
                                ),
                              ),
                              ReorderableDragStartListener(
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
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                  child: PulsePillButton(
                    label: 'SAVE AS PLAYLIST · ${formatDurationMs(
                      queue.fold<int>(
                        0,
                        (int sum, Song song) => sum + song.durationMs,
                      ),
                    )}',
                    expand: true,
                    height: 44,
                    onTap: () async {
                      final String? name =
                          await askForPlaylistName(context, ref);
                      if (name == null) return;
                      final PlaylistsController playlists =
                          ref.read(playlistsProvider);
                      await playlists.create(
                        name,
                        songIds: queue.map((Song s) => s.id).toList(),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Saved as "$name"')),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
