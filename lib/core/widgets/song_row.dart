import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models.dart';
import '../../services/player_controller.dart';
import '../../services/providers.dart';
import '../theme/pulse_colors.dart';
import 'pulse_widgets.dart';
import 'song_actions.dart';

/// One song row: artwork, title, artist and the three dot menu.
class SongRow extends ConsumerWidget {
  const SongRow({
    super.key,
    required this.song,
    this.onTap,
    this.showMenu = true,
    this.subtitle,
    this.trailing,
    this.selected = false,
  });

  final Song song;
  final VoidCallback? onTap;
  final bool showMenu;
  final String? subtitle;
  final Widget? trailing;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PulseColors c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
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
                      color: selected ? c.accent : c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle ?? song.artist,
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
            if (trailing != null) trailing!,
            if (showMenu)
              Builder(
                builder: (BuildContext context) {
                  Offset? origin;
                  return Listener(
                    onPointerDown: (PointerDownEvent e) => origin = e.position,
                    child: PulseIconButton(
                      icon: Icons.more_vert_rounded,
                      size: 34,
                      iconSize: 18,
                      color: c.textSecondary,
                      onTap: () =>
                          showSongActions(context, ref, song, origin: origin),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Small square artwork tile used in horizontal rows.
class ArtworkTile extends ConsumerWidget {
  const ArtworkTile({
    super.key,
    required this.song,
    this.size = 96,
    this.caption,
  });

  final Song song;
  final double size;
  final String? caption;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PulseColors c = context.colors;
    return GestureDetector(
      onTap: () {
        final PlayerController player = ref.read(playerProvider);
        final List<Song> source = ref.read(libraryProvider).sortedSongs;
        player.playSong(song, source);
      },
      child: SizedBox(
        width: size,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            PulseArtwork(song: song, size: size, radius: 14),
            const SizedBox(height: 8),
            Text(
              song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              caption ?? song.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 10.5,
                color: c.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact song tile for grids of albums, artists and folders.
class CollectionCard extends StatelessWidget {
  const CollectionCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.artworkSong,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final Song? artworkSong;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AspectRatio(
            aspectRatio: 1,
            child: artworkSong != null
                ? PulseArtwork(song: artworkSong!, size: 200, radius: 16)
                : PulseThumb(seed: title.hashCode, size: 200, radius: 16),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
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
    );
  }
}
