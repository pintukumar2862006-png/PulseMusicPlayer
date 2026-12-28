import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models.dart';

/// The audio engine: wraps just_audio and reports to audio_service so
/// playback keeps running in the background with notification and
/// lock screen controls.
class PulseAudioHandler extends BaseAudioHandler with SeekHandler {
  PulseAudioHandler({required this.player});

  final AudioPlayer player;

  final List<Song> _songs = <Song>[];

  /// Current queue, in the order the user sees it.
  final ValueNotifier<List<Song>> queueNotifier =
      ValueNotifier<List<Song>>(const <Song>[]);

  StreamSubscription<PlaybackEvent>? _eventSub;
  StreamSubscription<ProcessingState>? _stateSub;
  StreamSubscription<int?>? _indexSub;

  List<Song> get songs => List<Song>.unmodifiable(_songs);

  int? get currentIndex => player.currentIndex;

  Song? get currentSong {
    final index = player.currentIndex;
    if (index == null || index < 0 || index >= _songs.length) return null;
    return _songs[index];
  }

  void start() {
    _eventSub = player.playbackEventStream.listen(
      _broadcastState,
      onError: (Object error, StackTrace stack) {
        // A broken file must never crash the player.
      },
    );
    _stateSub = player.processingStateStream.listen((ProcessingState state) {
      if (state == ProcessingState.completed && player.loopMode != LoopMode.one) {
        stop();
      }
    });
    _indexSub = player.currentIndexStream.listen((int? index) {
      if (index == null || index < 0 || index >= _songs.length) return;
      mediaItem.add(_mediaItem(_songs[index]));
    });
  }

  MediaItem _mediaItem(Song song) => MediaItem(
        id: song.uri.isNotEmpty ? song.uri : 'pulse://song/${song.id}',
        album: song.album,
        title: song.title,
        artist: song.artist,
        duration: song.duration,
        extras: <String, dynamic>{'songId': song.id},
      );

  AudioSource _source(Song song) {
    final path = song.path;
    if (path != null && path.isNotEmpty) {
      return AudioSource.file(path, tag: song.toMap());
    }
    return AudioSource.uri(Uri.parse(song.uri), tag: song.toMap());
  }

  // ------------------------------------------------------------- transport

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> stop() async {
    await player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() async {
    if (player.hasNext) {
      await player.seekToNext();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (player.position > const Duration(seconds: 3)) {
      await player.seek(Duration.zero);
      return;
    }
    if (player.hasPrevious) {
      await player.seekToPrevious();
    } else {
      await player.seek(Duration.zero);
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _songs.length) return;
    await player.seek(Duration.zero, index: index);
    unawaited(player.play());
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    if (repeatMode == AudioServiceRepeatMode.one) {
      await player.setLoopMode(LoopMode.one);
    } else if (repeatMode == AudioServiceRepeatMode.all ||
        repeatMode == AudioServiceRepeatMode.group) {
      await player.setLoopMode(LoopMode.all);
    } else {
      await player.setLoopMode(LoopMode.off);
    }
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode != AudioServiceShuffleMode.none;
    if (enabled) {
      await player.shuffle();
    }
    await player.setShuffleModeEnabled(enabled);
  }

  // ----------------------------------------------------------------- queue

  /// Replace the queue with [songs] and start at [startIndex].
  Future<void> setQueue(
    List<Song> songs, {
    int startIndex = 0,
    Duration? initialPosition,
    bool autoplay = true,
  }) async {
    if (songs.isEmpty) return;
    _songs
      ..clear()
      ..addAll(songs);
    queueNotifier.value = List<Song>.of(_songs);

    final index = startIndex.clamp(0, _songs.length - 1);
    queue.add(_songs.map(_mediaItem).toList());
    mediaItem.add(_mediaItem(_songs[index]));

    try {
      await player.setAudioSources(
        _songs.map(_source).toList(),
        initialIndex: index,
        initialPosition: initialPosition ?? Duration.zero,
      );
    } catch (error) {
      // Keep going: one unreadable file must not stop the queue.
    }
    if (autoplay) unawaited(player.play());
  }

  /// Play one song from a list (the list becomes the new queue).
  Future<void> playFrom(List<Song> songs, Song song) async {
    var index = songs.indexWhere((Song s) => s.id == song.id);
    if (index < 0) index = 0;
    await setQueue(songs, startIndex: index);
  }

  Future<void> addNext(Song song) async {
    if (_songs.isEmpty) {
      await setQueue(<Song>[song]);
      return;
    }
    final current = player.currentIndex ?? _songs.length - 1;
    final insertAt = (current + 1).clamp(0, _songs.length);
    _songs.insert(insertAt, song);
    queueNotifier.value = List<Song>.of(_songs);
    queue.add(_songs.map(_mediaItem).toList());
    await player.insertAudioSource(insertAt, _source(song));
  }

  Future<void> addToEnd(Song song) async {
    if (_songs.isEmpty) {
      await setQueue(<Song>[song]);
      return;
    }
    _songs.add(song);
    queueNotifier.value = List<Song>.of(_songs);
    queue.add(_songs.map(_mediaItem).toList());
    await player.addAudioSource(_source(song));
  }

  Future<void> insertAt(int index, Song song) async {
    final at = index.clamp(0, _songs.length);
    _songs.insert(at, song);
    queueNotifier.value = List<Song>.of(_songs);
    queue.add(_songs.map(_mediaItem).toList());
    await player.insertAudioSource(at, _source(song));
  }

  Future<void> removeAt(int index) async {
    if (index < 0 || index >= _songs.length) return;
    final removed = _songs.removeAt(index);
    queueNotifier.value = List<Song>.of(_songs);
    queue.add(_songs.map(_mediaItem).toList());
    if (_songs.isEmpty) {
      await player.stop();
      await player.clearAudioSources();
      return;
    }
    try {
      await player.removeAudioSourceAt(index);
    } catch (error) {
      // Fall back to reloading the queue without the removed song.
      await setQueue(<Song>[..._songs], autoplay: player.playing);
    }
    if (removed.id == -1) return;
  }

  Future<void> moveItem(int from, int to) async {
    if (from < 0 || from >= _songs.length) return;
    final target = to.clamp(0, _songs.length - 1);
    if (from == target) return;
    final song = _songs.removeAt(from);
    _songs.insert(target, song);
    queueNotifier.value = List<Song>.of(_songs);
    queue.add(_songs.map(_mediaItem).toList());
    await player.moveAudioSource(from, target);
  }

  Future<void> clearQueue() async {
    _songs.clear();
    queueNotifier.value = const <Song>[];
    queue.add(const <MediaItem>[]);
    await player.stop();
    await player.clearAudioSources();
  }

  @override
  Future<void> setSpeed(double speed) => player.setSpeed(speed);

  // ---------------------------------------------------------------- state

  void _broadcastState(PlaybackEvent event) {
    final bool playing = player.playing;
    final AudioProcessingState processing;
    switch (player.processingState) {
      case ProcessingState.idle:
        processing = AudioProcessingState.idle;
      case ProcessingState.loading:
        processing = AudioProcessingState.loading;
      case ProcessingState.buffering:
        processing = AudioProcessingState.buffering;
      case ProcessingState.ready:
        processing = AudioProcessingState.ready;
      case ProcessingState.completed:
        processing = AudioProcessingState.completed;
    }

    playbackState.add(
      PlaybackState(
        controls: <MediaControl>[
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const <MediaAction>{MediaAction.seek},
        androidCompactActionIndices: const <int>[0, 1, 2],
        processingState: processing,
        playing: playing,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
        queueIndex: event.currentIndex,
      ),
    );
  }

  @override
  Future<void> onTaskRemoved() async {
    await pause();
  }

  Future<void> disposeHandler() async {
    await _eventSub?.cancel();
    await _stateSub?.cancel();
    await _indexSub?.cancel();
    queueNotifier.dispose();
    await player.dispose();
  }
}
