import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../core/widgets/song_row.dart';
import '../../data/models.dart';
import '../../services/library_controller.dart';
import '../../services/player_controller.dart';
import '../../services/providers.dart';
import '../player/now_playing_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PulseColors c = context.colors;
    final LibraryController library = ref.watch(libraryProvider);
    final PlayerController player = ref.watch(playerProvider);

    if (library.songs.isEmpty) {
      return SafeArea(
        child: PulseEmptyState(
          icon: Icons.library_music_outlined,
          title: 'Your library is empty',
          message: 'Scan your phone to bring your music into Pulse.',
          actionLabel: 'SCAN MY MUSIC',
          onAction: () => library.scan(),
        ),
      );
    }

    final List<Song> recent = library.recentlyPlayed;
    final List<Song> most = library.mostPlayed.take(10).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 170),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  greetingFor(DateTime.now()),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
              PulseIconButton(
                icon: Icons.tune_rounded,
                iconSize: 20,
                color: c.textSecondary,
                onTap: () => _showOptions(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _SmartMixCard(songs: library.smartMix, player: player),
          const SizedBox(height: 26),
          const PulseSectionTitle('Recently played'),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Songs you play will show up here.',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12.5,
                  color: c.textSecondary,
                ),
              ),
            )
          else
            VelocityTilt(
              builder: (BuildContext context, ValueListenable<double> tilt) =>
                  SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: recent.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (BuildContext context, int index) => TiltItem(
                    tilt: tilt,
                    child: ArtworkTile(song: recent[index]),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),
          const PulseSectionTitle('Most played'),
          if (most.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Play a few songs and your top picks will build here.',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12.5,
                  color: c.textSecondary,
                ),
              ),
            )
          else
            ...most.map(
              (Song song) => SongRow(
                song: song,
                subtitle:
                    '${song.artist} · ${library.playCounts[song.id] ?? 0} plays',
                onTap: () => player.playSong(song, library.sortedSongs),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showOptions(BuildContext context, WidgetRef ref) async {
    final LibraryController library = ref.read(libraryProvider);
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        final PulseColors c = sheetContext.colors;
        Widget row(IconData icon, String label, VoidCallback onTap,
            {bool selected = false}) {
          return ListTile(
            dense: true,
            leading: Icon(icon,
                size: 20, color: selected ? c.accent : c.textSecondary),
            title: Text(
              label,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 13.5,
                color: selected ? c.accent : c.textPrimary,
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
              const SizedBox(height: 14),
              row(Icons.refresh_rounded, 'Rescan my music', () {
                library.scan();
              }),
              row(Icons.sort_by_alpha_rounded, 'Sort by name', () {
                library.setSort(LibrarySort.title);
              }, selected: library.sort == LibrarySort.title),
              row(Icons.schedule_rounded, 'Sort by date added', () {
                library.setSort(LibrarySort.dateAdded);
              }, selected: library.sort == LibrarySort.dateAdded),
              row(Icons.timer_outlined, 'Sort by duration', () {
                library.setSort(LibrarySort.duration);
              }, selected: library.sort == LibrarySort.duration),
              row(Icons.equalizer_rounded, 'Open equalizer', () {
                openEqualizer(context);
              }),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }
}

class _SmartMixCard extends StatelessWidget {
  const _SmartMixCard({required this.songs, required this.player});

  final List<Song> songs;
  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return GestureDetector(
      onTap: songs.isEmpty ? null : () => player.shufflePlay(songs),
      child: Container(
        height: 186,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.asset(
              'assets/images/smart_mix_cover.png',
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
            ),
            // Soft dark fade on the left so the white text stays readable.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: <Color>[Color(0xB3000000), Color(0x00000000)],
                  stops: <double>[0.0, 0.62],
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Text(
                    'Smart Mix',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Made from your most played',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 12.5,
                      color: Color(0xCCFFFFFF),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
