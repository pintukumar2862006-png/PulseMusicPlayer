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
import '../search/search_screen.dart';
import 'collection_screen.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  static const List<String> _tabs = <String>[
    'Songs',
    'Albums',
    'Artists',
    'Folders',
  ];
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final LibraryController library = ref.watch(libraryProvider);
    final PlayerController player = ref.watch(playerProvider);
    final bool loading = library.songs.isEmpty && library.scanning;

    return SafeArea(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: loading
            ? Column(
                key: const ValueKey<String>('skeleton'),
                children: <Widget>[
                  _header(context, library, player),
                  const Expanded(child: PulseSkeletonList()),
                ],
              )
            : CustomScrollView(
                key: const ValueKey<String>('content'),
                slivers: <Widget>[
                  SliverToBoxAdapter(
                    child: _header(context, library, player),
                  ),
                  if (library.songs.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: PulseEmptyState(
                        icon: Icons.library_music_outlined,
                        title: 'Nothing here yet',
                        message: 'Scan your phone to fill the library.',
                        actionLabel: 'SCAN MY MUSIC',
                        onAction: () => library.scan(),
                      ),
                    )
                  else if (_tab == 0)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 170),
                      sliver: SliverList.builder(
                        itemCount: library.sortedSongs.length,
                        itemBuilder: (BuildContext context, int index) {
                          final Song song = library.sortedSongs[index];
                          final bool playing = player.current?.id == song.id;
                          return SongRow(
                            song: song,
                            selected: playing,
                            onTap: () =>
                                player.playSong(song, library.sortedSongs),
                          );
                        },
                      ),
                    )
                  else
                    _buildGrouped(context, library, player),
                ],
              ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    LibraryController library,
    PlayerController player,
  ) {
    final PulseColors c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Library',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
              PulseIconButton(
                icon: Icons.search_rounded,
                iconSize: 22,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SearchScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: GlideTabs(
              labels: _tabs,
              index: _tab,
              onTap: (int index) => setState(() => _tab = index),
            ),
          ),
          const SizedBox(height: 16),
          if (_tab == 0)
            PulsePillButton(
              label: 'SHUFFLE ALL · ${library.songs.length} SONGS',
              icon: Icons.shuffle_rounded,
              expand: true,
              height: 42,
              enabled: library.songs.isNotEmpty,
              onTap: () => player.shufflePlay(library.sortedSongs),
            ),
          if (_tab == 0) const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildGrouped(
    BuildContext context,
    LibraryController library,
    PlayerController player,
  ) {
    final Map<String, List<Song>> groups = switch (_tab) {
      1 => library.albums,
      2 => library.artists,
      _ => library.folders,
    };
    final List<String> keys = library.sortedKeys(groups);

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 170),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 20,
          crossAxisSpacing: 16,
          childAspectRatio: 0.78,
        ),
        delegate: SliverChildBuilderDelegate(
          (BuildContext context, int index) {
            final String key = keys[index];
            final List<Song> songs = groups[key]!;
            return CollectionCard(
              title: key,
              subtitle: songCountLabel(songs.length),
              artworkSong: songs.first,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CollectionScreen(
                    title: key,
                    subtitle: songCountLabel(songs.length),
                    songs: songs,
                  ),
                ),
              ),
            );
          },
          childCount: keys.length,
        ),
      ),
    );
  }
}
