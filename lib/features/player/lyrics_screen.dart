import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../data/models.dart';
import '../../services/library_controller.dart';
import '../../services/player_controller.dart';
import '../../services/providers.dart';
import '../../services/settings_controller.dart';

class LyricLine {
  const LyricLine(this.time, this.text);

  final Duration? time;
  final String text;
}

class Lyrics {
  const Lyrics(this.lines, {required this.timed});

  final List<LyricLine> lines;
  final bool timed;
}

final RegExp _tag = RegExp(r'\[(\d{1,2}):(\d{1,2})(?:[.:](\d{1,3}))?\]');

Lyrics parseLyrics(String raw) {
  final List<LyricLine> lines = <LyricLine>[];
  bool timed = false;
  for (final String rawLine in raw.split('\n')) {
    final String line = rawLine.trimRight();
    if (line.trim().isEmpty) continue;
    final Iterable<RegExpMatch> matches = _tag.allMatches(line);
    if (matches.isEmpty) {
      lines.add(LyricLine(null, line.trim()));
      continue;
    }
    timed = true;
    final String text = line.replaceAll(_tag, '').trim();
    for (final RegExpMatch match in matches) {
      final int minutes = int.parse(match.group(1)!);
      final int seconds = int.parse(match.group(2)!);
      final String? fraction = match.group(3);
      int millis = 0;
      if (fraction != null) {
        millis = int.parse(fraction.padRight(3, '0').substring(0, 3));
      }
      lines.add(
        LyricLine(
          Duration(minutes: minutes, seconds: seconds, milliseconds: millis),
          text,
        ),
      );
    }
  }
  if (timed) {
    lines.sort((LyricLine a, LyricLine b) {
      final int left = a.time?.inMilliseconds ?? 0;
      final int right = b.time?.inMilliseconds ?? 0;
      return left.compareTo(right);
    });
  }
  return Lyrics(lines, timed: timed);
}

class LyricsScreen extends ConsumerStatefulWidget {
  const LyricsScreen({super.key, required this.song});

  final Song song;

  @override
  ConsumerState<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends ConsumerState<LyricsScreen> {
  static const double _lineHeight = 62;

  final ScrollController _scroll = ScrollController();
  Lyrics? _lyrics;
  String? _source;
  bool _loading = true;
  int _activeIndex = 0;
  StreamSubscription<Duration>? _positionSub;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);

    final SettingsController settings = ref.read(settingsProvider);
    final List<String> candidates = <String>[];

    final String? stored = settings.lyricsFileFor(widget.song.id);
    if (stored != null) candidates.add(stored);

    final String? path = widget.song.path;
    if (path != null) {
      final int dot = path.lastIndexOf('.');
      final String base = dot > 0 ? path.substring(0, dot) : path;
      candidates.add('$base.lrc');
      candidates.add('$base.txt');
    }

    Lyrics? parsed;
    String? source;
    for (final String candidate in candidates) {
      try {
        final File file = File(candidate);
        if (await file.exists()) {
          final String text = await file.readAsString();
          parsed = parseLyrics(text);
          source = candidate;
          break;
        }
      } catch (error) {
        // Try the next candidate.
      }
    }

    if (!mounted) return;
    setState(() {
      _lyrics = parsed;
      _source = source;
      _loading = false;
      _activeIndex = 0;
    });

    _positionSub?.cancel();
    if (parsed != null && parsed.timed) {
      _positionSub = ref
          .read(audioHandlerProvider)
          .player
          .createPositionStream(
            steps: 200,
            minPeriod: const Duration(milliseconds: 500),
            maxPeriod: const Duration(milliseconds: 500),
          )
          .listen(_onPosition);
    }
  }

  void _onPosition(Duration position) {
    final Lyrics? lyrics = _lyrics;
    if (lyrics == null || !lyrics.timed) return;
    int index = 0;
    for (int i = 0; i < lyrics.lines.length; i++) {
      final Duration? time = lyrics.lines[i].time;
      if (time != null && time <= position) {
        index = i;
      }
    }
    if (index != _activeIndex) {
      setState(() => _activeIndex = index);
      _scrollTo(index);
    }
  }

  void _scrollTo(int index) {
    if (!_scroll.hasClients) return;
    final double target = (index * _lineHeight) - 160;
    _scroll.animateTo(
      target.clamp(0.0, _scroll.position.maxScrollExtent),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _pickLyricsFile() async {
    try {
      final PlatformFile? picked = await FilePicker.pickFile(
        dialogTitle: 'Pick a lyrics file',
        type: FileType.custom,
        allowedExtensions: <String>['lrc', 'txt'],
      );
      if (picked == null || picked.path == null) return;
      await ref
          .read(settingsProvider)
          .setLyricsFile(widget.song.id, picked.path!);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open that file.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final LibraryController library = ref.watch(libraryProvider);
    final PlayerController player = ref.watch(playerProvider);
    final bool favourite = library.isFavourite(widget.song.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.song.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          PulseIconButton(
            icon: favourite
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: favourite ? c.accent : c.textSecondary,
            onTap: () => library.toggleFavourite(widget.song.id),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildBody(context, c, player),
    );
  }

  Widget _buildBody(BuildContext context, PulseColors c, PlayerController player) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }

    final Lyrics? lyrics = _lyrics;
    if (lyrics == null || lyrics.lines.isEmpty) {
      return PulseEmptyState(
        icon: Icons.lyrics_outlined,
        title: 'No lyrics yet',
        message:
            'Add an .lrc file for this song. Pulse looks for one next to the song first.',
        actionLabel: 'ADD LYRICS FILE',
        onAction: _pickLyricsFile,
      );
    }

    if (!lyrics.timed) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 60),
        children: <Widget>[
          ...lyrics.lines.map(
            (LyricLine line) => Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Text(
                line.text,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 15,
                  height: 1.5,
                  color: c.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: PulsePillButton(
              label: 'ADD TIMED LYRICS',
              icon: Icons.upload_file_rounded,
              height: 40,
              onTap: _pickLyricsFile,
            ),
          ),
        ],
      );
    }

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.only(top: 40, bottom: 80),
            itemExtent: _lineHeight,
            itemCount: lyrics.lines.length,
            itemBuilder: (BuildContext context, int index) {
              final LyricLine line = lyrics.lines[index];
              final bool active = index == _activeIndex;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final Duration? time = line.time;
                  if (time != null) player.seek(time);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: active ? c.accent : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    line.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 15.5,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                      height: 1.4,
                      color: active ? c.textPrimary : c.textSecondary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _source == null
                      ? 'Lyrics from file'
                      : _source!.split('/').last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 11,
                    color: c.textSecondary,
                  ),
                ),
              ),
              PulsePillButton(
                label: 'CHANGE FILE',
                height: 36,
                onTap: _pickLyricsFile,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
