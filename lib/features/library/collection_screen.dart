import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../core/widgets/song_row.dart';
import '../../data/models.dart';
import '../../services/player_controller.dart';
import '../../services/providers.dart';

/// Album, artist or folder detail page.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.songs,
  });

  final String title;
  final String subtitle;
  final List<Song> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PulseColors c = context.colors;
    final PlayerController player = ref.watch(playerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: CustomScrollView(
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      PulseArtwork(
                        song: songs.first,
                        size: 96,
                        radius: 18,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              subtitle,
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 12.5,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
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
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverList.builder(
              itemCount: songs.length,
              itemBuilder: (BuildContext context, int index) {
                final Song song = songs[index];
                return SongRow(
                  song: song,
                  selected: player.current?.id == song.id,
                  onTap: () => player.playSong(song, songs),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
