import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../core/widgets/song_actions.dart';
import '../../data/models.dart';
import '../../services/library_controller.dart';
import '../../services/player_controller.dart';
import '../../services/providers.dart';
import '../equalizer/equalizer_screen.dart';
import 'lyrics_screen.dart';
import 'queue_screen.dart';

/// Slide up from the bottom to open Now Playing.
Future<void> openNowPlaying(BuildContext context) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      pageBuilder: (_, __, ___) => const NowPlayingScreen(),
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondary,
        Widget child,
      ) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        );
      },
    ),
  );
}

Future<void> openEqualizer(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const EqualizerScreen()),
  );
}

class NowPlayingScreen extends ConsumerStatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final PlayerController player = ref.watch(playerProvider);
    final LibraryController library = ref.watch(libraryProvider);
    final Song? song = player.current;

    if (song == null) {
      return Scaffold(
        body: SafeArea(
          child: PulseEmptyState(
            icon: Icons.music_note_rounded,
            title: 'Nothing playing',
            message: 'Pick a song from your library to start listening.',
            actionLabel: 'CLOSE',
            onAction: () => Navigator.of(context).pop(),
          ),
        ),
      );
    }

    final bool favourite = library.isFavourite(song.id);

    return Scaffold(
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragEnd: (DragEndDetails details) {
            if ((details.primaryVelocity ?? 0) > 300) {
              Navigator.of(context).pop();
            }
          },
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
                child: Row(
                  children: <Widget>[
                    Text(
                      'Now playing',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: c.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    PulseIconButton(
                      icon: Icons.queue_music_rounded,
                      iconSize: 22,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const QueueScreen(),
                        ),
                      ),
                    ),
                    PulseIconButton(
                      icon: Icons.keyboard_arrow_down_rounded,
                      iconSize: 26,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double artSize = math.min(
                      constraints.maxWidth - 80,
                      constraints.maxHeight * 0.62,
                    );
                    return Center(
                      child: PulseArtwork(
                        song: song,
                        size: artSize,
                        circle: true,
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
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
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${song.artist} · ${song.formatLabel}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 12.5,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        LiquidHeart(
                          selected: favourite,
                          onTap: () => library.toggleFavourite(song.id),
                        ),
                        Builder(
                          builder: (BuildContext context) {
                            Offset? origin;
                            return Listener(
                              onPointerDown: (PointerDownEvent e) =>
                                  origin = e.position,
                              child: PulseIconButton(
                                icon: Icons.more_vert_rounded,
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
                      ],
                    ),
                    const SizedBox(height: 14),
                    _SeekBar(
                      dragValue: _dragValue,
                      onChanged: (double value) =>
                          setState(() => _dragValue = value),
                      onChangeEnd: (double value) {
                        setState(() => _dragValue = null);
                        player.seek(Duration(milliseconds: value.round()));
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        PulseIconButton(
                          icon: Icons.shuffle_rounded,
                          color: player.shuffleEnabled
                              ? c.accent
                              : c.textSecondary,
                          onTap: player.toggleShuffle,
                        ),
                        PulseIconButton(
                          icon: Icons.skip_previous_rounded,
                          iconSize: 30,
                          size: 48,
                          onTap: player.previous,
                        ),
                        _PlayButton(player: player),
                        PulseIconButton(
                          icon: Icons.skip_next_rounded,
                          iconSize: 30,
                          size: 48,
                          onTap: player.next,
                        ),
                        PulseIconButton(
                          icon: switch (player.loopMode) {
                            LoopMode.one => Icons.repeat_one_rounded,
                            LoopMode.all => Icons.repeat_rounded,
                            LoopMode.off => Icons.repeat_rounded,
                          },
                          color: player.loopMode == LoopMode.off
                              ? c.textSecondary
                              : c.accent,
                          onTap: player.cycleRepeat,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: <Widget>[
                                PulseChip(
                                  label: 'Lyrics',
                                  selected: false,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => LyricsScreen(song: song),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                PulseChip(
                                  label: 'Queue',
                                  selected: false,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const QueueScreen(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                PulseChip(
                                  label: 'Equalizer',
                                  selected: false,
                                  onTap: () => openEqualizer(context),
                                ),
                                const SizedBox(width: 8),
                                PulseChip(
                                  label: 'Timer',
                                  selected: player.isSleepTimerRunning,
                                  onTap: () =>
                                      _showTimerSheet(context, player),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => _showSpeedSheet(context, player),
                          child: Text(
                            '${player.speed.toStringAsFixed(2)}x',
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showTimerSheet(
      BuildContext context, PlayerController player) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        final PulseColors c = sheetContext.colors;
        const List<int> options = <int>[15, 30, 45, 60];
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  player.isSleepTimerRunning
                      ? 'Sleep timer is on'
                      : 'Sleep after',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
              ...options.map(
                (int minutes) => ListTile(
                  dense: true,
                  title: Text(
                    '$minutes minutes',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 13.5,
                      color: c.textPrimary,
                    ),
                  ),
                  trailing: Icon(
                    Icons.timer_outlined,
                    size: 18,
                    color: c.textSecondary,
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    player.startSleepTimer(minutes);
                  },
                ),
              ),
              ListTile(
                dense: true,
                title: Text(
                  'Turn off timer',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 13.5,
                    color: c.accent,
                  ),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  player.cancelSleepTimer();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showSpeedSheet(
      BuildContext context, PlayerController player) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        final PulseColors c = sheetContext.colors;
        const List<double> speeds = <double>[0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  'Playback speed',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: speeds
                    .map(
                      (double speed) => PulseChip(
                        label: '${speed.toStringAsFixed(2)}x',
                        selected: (player.speed - speed).abs() < 0.01,
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          player.setSpeed(speed);
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.player});

  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return GestureDetector(
      onTap: player.togglePlay,
      child: Container(
        width: 66,
        height: 66,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.solid,
          border: Border.all(color: c.solidBorder, width: 1.4),
        ),
        child: Icon(
          player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
          size: 32,
          color: c.onSolid,
        ),
      ),
    );
  }
}

class _SeekBar extends ConsumerStatefulWidget {
  const _SeekBar({
    required this.dragValue,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final double? dragValue;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  ConsumerState<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends ConsumerState<_SeekBar> {
  StreamSubscription<Duration>? _sub;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    // A slower position stream (2 updates a second) is plenty for the bar.
    _sub = ref
        .read(audioHandlerProvider)
        .player
        .createPositionStream(
          steps: 200,
          minPeriod: const Duration(milliseconds: 500),
          maxPeriod: const Duration(milliseconds: 500),
        )
        .listen((Duration position) {
      if (mounted) setState(() => _position = position);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final AudioPlayer player = ref.watch(audioHandlerProvider).player;

    return StreamBuilder<Duration?>(
      stream: player.durationStream,
      builder: (BuildContext context, AsyncSnapshot<Duration?> durationSnap) {
        final Duration total = durationSnap.data ?? Duration.zero;
        final int maxMs = total.inMilliseconds > 0 ? total.inMilliseconds : 1;
        final double position = widget.dragValue ??
            _position.inMilliseconds.toDouble();
        final double value = position.clamp(0.0, maxMs.toDouble());
        return Column(
          children: <Widget>[
            Slider(
              value: value,
              max: maxMs.toDouble(),
              onChanged: widget.onChanged,
              onChangeEnd: widget.onChangeEnd,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    formatDuration(Duration(milliseconds: value.round())),
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 11,
                      color: c.textSecondary,
                    ),
                  ),
                  Text(
                    formatDuration(total),
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 11,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
