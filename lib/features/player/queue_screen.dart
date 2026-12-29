import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../core/widgets/song_actions.dart';
import '../../data/models.dart';
import '../../services/player_controller.dart';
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
                              Builder(
                                builder: (BuildContext context) {
                                  Offset? origin;
                                  return Listener(
                                    onPointerDown: (PointerDownEvent e) =>
                                        origin = e.position,
                                    child: PulseIconButton(
                                      icon: Icons.more_vert_rounded,
                                      size: 32,
                                      iconSize: 18,
                                      color: c.textSecondary,
                                      onTap: () => showSongActions(
                                        context,
                                        ref,
                                        song,
                                        origin: origin,
                                      ),
                                    ),
                                  );
                                },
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
                  child: _SaveQueueButton(queue: queue),
                ),
              ],
            ),
    );
  }
}

/// "Save as playlist" button that shows a spinner while the playlist is saved.
class _SaveQueueButton extends ConsumerStatefulWidget {
  const _SaveQueueButton({required this.queue});

  final List<Song> queue;

  @override
  ConsumerState<_SaveQueueButton> createState() => _SaveQueueButtonState();
}

class _SaveQueueButtonState extends ConsumerState<_SaveQueueButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final String total = formatDurationMs(
      widget.queue.fold<int>(0, (int sum, Song song) => sum + song.durationMs),
    );
    return PulsePillButton(
      label: 'SAVE AS PLAYLIST · $total',
      expand: true,
      height: 44,
      busy: _busy,
      onTap: () async {
        final String? name = await askForPlaylistName(context, ref);
        if (name == null) return;
        setState(() => _busy = true);
        await ref.read(playlistsProvider).create(
              name,
              songIds: widget.queue.map((Song s) => s.id).toList(),
            );
        if (!context.mounted) return;
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved as "$name"')),
        );
      },
    );
  }
}
