import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models.dart';
import '../data/pulse_store.dart';
import 'library_controller.dart';
import 'pulse_audio_handler.dart';
import 'settings_controller.dart';

/// UI facing player state: what is playing, the queue, repeat, shuffle,
/// speed, sleep timer and crossfade.
class PlayerController extends ChangeNotifier {
  PlayerController({
    required this.handler,
    required this.store,
    required this.library,
    required this.settings,
  }) {
    _subs.add(handler.player.playerStateStream.listen(_onPlayerState));
    _subs.add(handler.player.currentIndexStream.listen(_onIndex));
    _subs.add(handler.player.loopModeStream.listen((LoopMode mode) {
      loopMode = mode;
      notifyListeners();
    }));
    _subs.add(handler.player.shuffleModeEnabledStream.listen((bool value) {
      shuffleEnabled = value;
      notifyListeners();
    }));
    _subs.add(handler.player.speedStream.listen((double value) {
      speed = value;
      notifyListeners();
    }));
    handler.queueNotifier.addListener(_onQueue);
    settings.addListener(_onSettingsChanged);
  }

  final PulseAudioHandler handler;
  final PulseStore store;
  final LibraryController library;
  final SettingsController settings;

  final List<StreamSubscription<dynamic>> _subs = <StreamSubscription<dynamic>>[];
  StreamSubscription<Duration>? _positionSub;
  Timer? _saveTimer;

  bool playing = false;
  ProcessingState processing = ProcessingState.idle;
  LoopMode loopMode = LoopMode.off;
  bool shuffleEnabled = false;
  double speed = 1.0;

  Timer? _sleepTimer;
  DateTime? sleepTimerEndsAt;

  bool _fading = false;
  double _volume = 1.0;

  // ---------------------------------------------------------------- getters

  Song? get current => handler.currentSong;

  List<Song> get queue => handler.queueNotifier.value;

  int get queueIndex => handler.currentIndex ?? 0;

  Duration get position => handler.player.position;

  Duration? get duration => handler.player.duration;

  bool get isSleepTimerRunning => _sleepTimer != null;

  // -------------------------------------------------------------- transport

  Future<void> playSong(Song song, List<Song> from) => handler.playFrom(from, song);

  Future<void> playAll(List<Song> songs, {int startIndex = 0}) =>
      handler.setQueue(songs, startIndex: startIndex);

  Future<void> shufflePlay(List<Song> songs) async {
    if (songs.isEmpty) return;
    final List<Song> copy = List<Song>.of(songs)..shuffle();
    await handler.setQueue(copy, startIndex: 0);
    if (!handler.player.shuffleModeEnabled) {
      await handler.player.setShuffleModeEnabled(true);
    }
  }

  Future<void> togglePlay() async {
    if (handler.player.playing) {
      await handler.pause();
    } else {
      await handler.play();
    }
  }

  Future<void> next() => handler.skipToNext();

  Future<void> previous() => handler.skipToPrevious();

  Future<void> seek(Duration position) => handler.seek(position);

  Future<void> toggleShuffle() async {
    final bool next = !handler.player.shuffleModeEnabled;
    if (next) {
      await handler.player.shuffle();
    }
    await handler.player.setShuffleModeEnabled(next);
  }

  Future<void> cycleRepeat() async {
    final LoopMode current = handler.player.loopMode;
    final LoopMode next = switch (current) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    await handler.player.setLoopMode(next);
  }

  Future<void> setSpeed(double value) => handler.setSpeed(value.clamp(0.5, 2.0));

  Future<void> playNext(Song song) => handler.addNext(song);

  Future<void> addToQueue(Song song) => handler.addToEnd(song);

  Future<void> removeFromQueue(int index) => handler.removeAt(index);

  Future<void> insertIntoQueue(int index, Song song) => handler.insertAt(index, song);

  Future<void> moveInQueue(int from, int to) => handler.moveItem(from, to);

  // ------------------------------------------------------------ sleep timer

  void startSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    sleepTimerEndsAt = DateTime.now().add(Duration(minutes: minutes));
    _sleepTimer = Timer(Duration(minutes: minutes), _sleepNow);
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    sleepTimerEndsAt = null;
    notifyListeners();
  }

  Future<void> _sleepNow() async {
    final AudioPlayer player = handler.player;
    for (int i = 1; i <= 10; i++) {
      await player.setVolume((1 - i / 10).clamp(0.0, 1.0));
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    await handler.pause();
    await player.setVolume(1.0);
    _volume = 1.0;
    _sleepTimer = null;
    sleepTimerEndsAt = null;
    notifyListeners();
  }

  // ------------------------------------------------------------ session

  /// Restore the last queue and position without starting playback.
  Future<void> restoreSession() async {
    if (library.songs.isEmpty) return;
    final List<int> ids = store.loadQueueIds();
    final List<Song> saved =
        ids.map(library.byId).whereType<Song>().toList(growable: false);
    final int? lastId = store.lastSongId;
    final Duration position = Duration(milliseconds: store.lastPositionMs);

    if (saved.isNotEmpty) {
      int index = lastId == null ? 0 : saved.indexWhere((Song s) => s.id == lastId);
      if (index < 0) index = 0;
      await handler.setQueue(saved,
          startIndex: index, initialPosition: position, autoplay: false);
      return;
    }
    if (lastId != null) {
      final List<Song> songs = library.sortedSongs;
      final int index = songs.indexWhere((Song s) => s.id == lastId);
      if (index >= 0) {
        await handler.setQueue(songs,
            startIndex: index, initialPosition: position, autoplay: false);
      }
    }
  }

  // -------------------------------------------------------------- internals

  void _onPlayerState(PlayerState state) {
    final bool wasPlaying = playing;
    playing = state.playing;
    processing = state.processingState;
    if (playing && !wasPlaying) {
      final Song? song = current;
      if (song != null) library.onPlayRecorded(song.id);
    }
    if (playing != wasPlaying) {
      _syncPositionSub();
      _syncSaveTimer();
      if (!playing) _persist();
    }
    notifyListeners();
  }

  void _onSettingsChanged() => _syncPositionSub();

  /// The position timer only runs while playing with crossfade on,
  /// so nothing ticks in the background when it is not needed.
  void _syncPositionSub() {
    final bool need = playing && settings.crossfadeSeconds > 0;
    if (need && _positionSub == null) {
      _positionSub = handler.player
          .createPositionStream(
            steps: 200,
            minPeriod: const Duration(seconds: 1),
            maxPeriod: const Duration(seconds: 1),
          )
          .listen(_onPosition);
    } else if (!need && _positionSub != null) {
      _positionSub!.cancel();
      _positionSub = null;
      if (_fading) _resetVolume();
    }
  }

  /// Save the position every 15 seconds, and only while playing.
  void _syncSaveTimer() {
    if (playing && _saveTimer == null) {
      _saveTimer = Timer.periodic(const Duration(seconds: 15), (_) => _persist());
    } else if (!playing && _saveTimer != null) {
      _saveTimer!.cancel();
      _saveTimer = null;
    }
  }

  void _onIndex(int? index) {
    if (_fading) _resetVolume();
    _persist();
    notifyListeners();
  }

  void _onQueue() {
    _persist();
    notifyListeners();
  }

  void _onPosition(Duration position) {
    final Duration? total = handler.player.duration;
    if (total == null) return;
    final int cross = settings.crossfadeSeconds;
    if (cross <= 0) {
      if (_fading) _resetVolume();
      return;
    }
    if (!handler.player.playing) return;
    final Duration remaining = total - position;
    if (!_fading &&
        remaining > Duration.zero &&
        remaining <= Duration(seconds: cross)) {
      _fading = true;
      _fadeOut(cross);
    }
  }

  Future<void> _fadeOut(int seconds) async {
    const int steps = 10;
    final int stepMs = (seconds * 1000 ~/ steps).clamp(60, 2000);
    for (int i = 1; i <= steps; i++) {
      if (!_fading) return;
      _volume = (1 - i / steps).clamp(0.05, 1.0);
      await handler.player.setVolume(_volume);
      await Future<void>.delayed(Duration(milliseconds: stepMs));
    }
  }

  void _resetVolume() {
    _fading = false;
    _volume = 1.0;
    handler.player.setVolume(1.0);
  }

  void _persist() {
    final List<Song> songs = queue;
    if (songs.isEmpty) return;
    store.saveQueue(songs.map((Song s) => s.id).toList(), queueIndex);
    final Song? song = current;
    if (song != null) {
      store.saveLastSession(song.id, handler.player.position.inMilliseconds);
    }
  }

  @override
  void dispose() {
    for (final StreamSubscription<dynamic> sub in _subs) {
      sub.cancel();
    }
    _positionSub?.cancel();
    _saveTimer?.cancel();
    _sleepTimer?.cancel();
    settings.removeListener(_onSettingsChanged);
    handler.queueNotifier.removeListener(_onQueue);
    super.dispose();
  }
}
