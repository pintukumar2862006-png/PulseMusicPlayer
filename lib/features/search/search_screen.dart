import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../data/models.dart';
import '../../services/library_controller.dart';
import '../../services/player_controller.dart';
import '../../services/providers.dart';
import '../library/collection_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  static const List<String> _filters = <String>['All', 'Songs', 'Albums', 'Artists'];

  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  int _filter = 0;
  bool _expanded = false;
  List<String> _recent = <String>[];

  @override
  void initState() {
    super.initState();
    _recent = ref.read(storeProvider).loadRecentSearches();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  Future<void> _saveSearch(String value) async {
    final String query = value.trim();
    if (query.isEmpty) return;
    _recent.remove(query);
    _recent.insert(0, query);
    if (_recent.length > 8) _recent = _recent.sublist(0, 8);
    await ref.read(storeProvider).saveRecentSearches(_recent);
  }

  Future<void> _clearRecent() async {
    setState(() => _recent = <String>[]);
    await ref.read(storeProvider).saveRecentSearches(<String>[]);
  }

  void _applyQuery(String value) {
    _controller.text = value;
    _controller.selection =
        TextSelection.collapsed(offset: value.length);
    setState(() => _query = value.trim());
    _saveSearch(value);
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final LibraryController library = ref.watch(libraryProvider);
    final PlayerController player = ref.watch(playerProvider);

    final String query = _query.toLowerCase();

    final List<Song> songResults = query.isEmpty
        ? <Song>[]
        : library.sortedSongs
            .where((Song s) =>
                s.title.toLowerCase().contains(query) ||
                s.artist.toLowerCase().contains(query) ||
                s.album.toLowerCase().contains(query))
            .toList();

    final List<String> albumResults = query.isEmpty
        ? <String>[]
        : library
            .sortedKeys(library.albums)
            .where((String name) => name.toLowerCase().contains(query))
            .toList();

    final List<String> artistResults = query.isEmpty
        ? <String>[]
        : library
            .sortedKeys(library.artists)
            .where((String name) => name.toLowerCase().contains(query))
            .toList();

    final bool showSongs = _filter == 0 || _filter == 1;
    final bool showAlbums = _filter == 0 || _filter == 2;
    final bool showArtists = _filter == 0 || _filter == 3;

    final bool hasResults =
        (showSongs && songResults.isNotEmpty) ||
        (showAlbums && albumResults.isNotEmpty) ||
        (showArtists && artistResults.isNotEmpty);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (Widget child, Animation<double> animation) =>
                  SizeTransition(
                sizeFactor: animation,
                axisAlignment: -1,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: _expanded ? _searchField(c) : _searchTitle(c),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GlideTabs(
              labels: _filters,
              index: _filter,
              onTap: (int index) => setState(() => _filter = index),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: query.isEmpty
                ? _buildRecent(context, c)
                : hasResults
                    ? ListView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 170),
                        children: <Widget>[
                          if (showSongs && songResults.isNotEmpty) ...<Widget>[
                            const PulseSectionTitle('Top results'),
                            ...songResults.take(30).map(
                                  (Song song) => _ResultRow(
                                    song: song,
                                    query: _query,
                                    selected: player.current?.id == song.id,
                                    onTap: () {
                                      _saveSearch(_query);
                                      player.playSong(song, songResults);
                                    },
                                  ),
                                ),
                          ],
                          if (showAlbums && albumResults.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 16),
                            const PulseSectionTitle('Albums'),
                            ...albumResults.take(10).map(
                                  (String name) => _CollectionResultRow(
                                    title: name,
                                    subtitle: songCountLabel(
                                        library.albums[name]!.length),
                                    query: _query,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => CollectionScreen(
                                          title: name,
                                          subtitle: songCountLabel(
                                              library.albums[name]!.length),
                                          songs: library.albums[name]!,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                          ],
                          if (showArtists && artistResults.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 16),
                            const PulseSectionTitle('Artists'),
                            ...artistResults.take(10).map(
                                  (String name) => _CollectionResultRow(
                                    title: name,
                                    subtitle: songCountLabel(
                                        library.artists[name]!.length),
                                    query: _query,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => CollectionScreen(
                                          title: name,
                                          subtitle: songCountLabel(
                                              library.artists[name]!.length),
                                          songs: library.artists[name]!,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                          ],
                        ],
                      )
                    : PulseEmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No results',
                        message: 'Nothing matches "$_query". Try a different word.',
                      ),
          ),
        ],
      ),
    );
  }

  Widget _searchTitle(PulseColors c) {
    return Row(
      key: const ValueKey<String>('title'),
      children: <Widget>[
        Expanded(
          child: Text(
            'Search',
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
          onTap: () => setState(() => _expanded = true),
        ),
        PulseIconButton(
          icon: Icons.tune_rounded,
          iconSize: 20,
          color: c.textSecondary,
          onTap: () => setState(() => _filter = 0),
        ),
      ],
    );
  }

  Widget _searchField(PulseColors c) {
    return Row(
      key: const ValueKey<String>('field'),
      children: <Widget>[
        Expanded(
          child: TextField(
            controller: _controller,
            autofocus: true,
            onChanged: _onChanged,
            onSubmitted: (String value) => _saveSearch(value),
            textInputAction: TextInputAction.search,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 13.5,
              color: c.textPrimary,
            ),
            decoration: const InputDecoration(
              hintText: 'Songs, artists, albums',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
            ),
          ),
        ),
        const SizedBox(width: 6),
        PulseIconButton(
          icon: Icons.close_rounded,
          onTap: () => setState(() {
            _expanded = false;
            _controller.clear();
            _query = '';
          }),
        ),
      ],
    );
  }

  Widget _buildRecent(BuildContext context, PulseColors c) {
    if (_recent.isEmpty) {
      return const PulseEmptyState(
        icon: Icons.search_rounded,
        title: 'Search your music',
        message: 'Find any song, artist or album, even without internet.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 170),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Recent searches',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
            ),
            TextButton(
              onPressed: _clearRecent,
              child: Text(
                'Clear',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12.5,
                  color: c.textSecondary,
                ),
              ),
            ),
          ],
        ),
        ..._recent.map(
          (String item) => InkWell(
            onTap: () => _applyQuery(item),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: <Widget>[
                  Icon(Icons.history_rounded,
                      size: 18, color: c.textSecondary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 13,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ResultRow extends ConsumerWidget {
  const _ResultRow({
    required this.song,
    required this.query,
    required this.selected,
    required this.onTap,
  });

  final Song song;
  final String query;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PulseColors c = context.colors;
    final TextStyle titleStyle = TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      color: selected ? c.accent : c.textPrimary,
    );
    final TextStyle matchStyle = titleStyle.copyWith(color: c.accent);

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
                  highlightText(song.title, query, titleStyle, matchStyle),
                  const SizedBox(height: 3),
                  highlightText(
                    song.artist,
                    query,
                    TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 11.5,
                      color: c.textSecondary,
                    ),
                    TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: c.accent,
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

class _CollectionResultRow extends StatelessWidget {
  const _CollectionResultRow({
    required this.title,
    required this.subtitle,
    required this.query,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final TextStyle titleStyle = TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      color: c.textPrimary,
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: <Widget>[
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border),
              ),
              child: Icon(Icons.album_rounded,
                  size: 22, color: c.textSecondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  highlightText(
                    title,
                    query,
                    titleStyle,
                    titleStyle.copyWith(color: c.accent),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 11.5,
                      color: c.textSecondary,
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

/// Draws [text] with every match of [query] in the accent colour.
Widget highlightText(
  String text,
  String query,
  TextStyle base,
  TextStyle match,
) {
  if (query.isEmpty) {
    return Text(text, style: base, maxLines: 1, overflow: TextOverflow.ellipsis);
  }
  final String lowerText = text.toLowerCase();
  final String lowerQuery = query.toLowerCase();
  final List<TextSpan> spans = <TextSpan>[];
  int start = 0;
  while (true) {
    final int index = lowerText.indexOf(lowerQuery, start);
    if (index < 0) break;
    if (index > start) {
      spans.add(TextSpan(text: text.substring(start, index)));
    }
    spans.add(TextSpan(
      text: text.substring(index, index + lowerQuery.length),
      style: match,
    ));
    start = index + lowerQuery.length;
  }
  if (start < text.length) {
    spans.add(TextSpan(text: text.substring(start)));
  }
  return Text.rich(
    TextSpan(style: base, children: spans),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
}
