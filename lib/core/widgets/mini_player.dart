import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models.dart';
import '../../features/player/now_playing_screen.dart';
import '../../services/player_controller.dart';
import '../../services/providers.dart';
import '../theme/pulse_colors.dart';
import 'pulse_widgets.dart';

/// Persistent mini player that sits above the bottom navigation.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlayerController player = ref.watch(playerProvider);
    final Song? song = player.current;
    if (song == null) return const SizedBox.shrink();

    final PulseColors c = context.colors;
    return GestureDetector(
      onTap: () => openNowPlaying(context),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: <Widget>[
            PulseArtwork(song: song, size: 40, radius: 10),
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
                      fontSize: 12.5,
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
                      fontSize: 11,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            PulseIconButton(
              icon: player.playing
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
              iconSize: 24,
              size: 38,
              onTap: player.togglePlay,
            ),
            PulseIconButton(
              icon: Icons.skip_next_rounded,
              iconSize: 22,
              size: 38,
              onTap: player.next,
            ),
          ],
        ),
      ),
    );
  }
}
