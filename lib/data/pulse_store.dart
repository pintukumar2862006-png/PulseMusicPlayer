import 'package:hive_flutter/hive_flutter.dart';

import 'models.dart';

/// All local storage. Everything Pulse remembers lives here: settings,
/// the scanned library, play counts, history, favourites, playlists,
/// the queue, recent searches and the last played position.
class PulseStore {
  PulseStore(this._settings, this._library, this._stats, this._playlists);

  final Box<dynamic> _settings;
  final Box<dynamic> _library;
  final Box<dynamic> _stats;
  final Box<dynamic> _playlists;

  static Future<PulseStore> open() async {
    await Hive.initFlutter();
    final settings = await Hive.openBox<dynamic>('pulse_settings');
    final library = await Hive.openBox<dynamic>('pulse_library');
    final stats = await Hive.openBox<dynamic>('pulse_stats');
    final playlists = await Hive.openBox<dynamic>('pulse_playlists');
    return PulseStore(settings, library, stats, playlists);
  }

  // ---------------------------------------------------------------- settings

  T _setting<T>(String key, T fallback) {
    final value = _settings.get(key);
    return value is T ? value : fallback;
  }

  Future<void> setSetting(String key, Object? value) => _settings.put(key, value);

  String get themeModeName => _setting<String>('themeMode', 'system');
  set themeModeName(String value) => setSetting('themeMode', value);

  int get sleepTimerMinutes => _setting<int>('sleepTimerMinutes', 30);
  set sleepTimerMinutes(int value) => setSetting('sleepTimerMinutes', value);

  int get crossfadeSeconds => _setting<int>('crossfadeSeconds', 5);
  set crossfadeSeconds(int value) => setSetting('crossfadeSeconds', value);

  bool get gapless => _setting<bool>('gapless', true);
  set gapless(bool value) => setSetting('gapless', value);

  bool get hideShortAudio => _setting<bool>('hideShortAudio', false);
  set hideShortAudio(bool value) => setSetting('hideShortAudio', value);

  bool get headsetControls => _setting<bool>('headsetControls', true);
  set headsetControls(bool value) => setSetting('headsetControls', value);

  List<String> get scanFolders =>
      (_setting<List<dynamic>>('scanFolders', const <dynamic>[]))
          .map((dynamic e) => '$e')
          .toList();
  set scanFolders(List<String> value) => setSetting('scanFolders', value);

  // ---------------------------------------------------------------- library

  List<Song> loadSongs() {
    final raw = _library.get('songs');
    if (raw is! List) return <Song>[];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map(Song.fromMap)
        .toList(growable: true);
  }

  Future<void> saveSongs(List<Song> songs) =>
      _library.put('songs', songs.map((Song s) => s.toMap()).toList());

  // ------------------------------------------------------------------ stats

  Map<int, int> loadPlayCounts() {
    final raw = _stats.get('plays');
    final out = <int, int>{};
    if (raw is Map) {
      raw.forEach((dynamic key, dynamic value) {
        final id = int.tryParse('$key');
        if (id != null && value is num) out[id] = value.toInt();
      });
    }
    return out;
  }

  Future<void> savePlayCounts(Map<int, int> counts) => _stats.put(
        'plays',
        counts.map((int key, int value) => MapEntry<String, int>('$key', value)),
      );

  List<int> loadHistory() {
    final raw = _stats.get('history');
    if (raw is! List) return <int>[];
    return raw.whereType<num>().map((num e) => e.toInt()).toList();
  }

  Future<void> saveHistory(List<int> ids) => _stats.put('history', ids);

  List<int> loadFavourites() {
    final raw = _stats.get('favourites');
    if (raw is! List) return <int>[];
    return raw.whereType<num>().map((num e) => e.toInt()).toList();
  }

  Future<void> saveFavourites(List<int> ids) =>
      _stats.put('favourites', ids);

  Map<String, String> loadLyricsMap() {
    final raw = _stats.get('lyrics');
    final out = <String, String>{};
    if (raw is Map) {
      raw.forEach((dynamic key, dynamic value) => out['$key'] = '$value');
    }
    return out;
  }

  Future<void> saveLyricsMap(Map<String, String> map) =>
      _stats.put('lyrics', map);

  int? get lastSongId {
    final raw = _stats.get('lastSongId');
    return raw is num ? raw.toInt() : null;
  }

  Future<void> saveLastSession(int songId, int positionMs) async {
    await _stats.put('lastSongId', songId);
    await _stats.put('lastPositionMs', positionMs);
  }

  int get lastPositionMs {
    final raw = _stats.get('lastPositionMs');
    return raw is num ? raw.toInt() : 0;
  }

  List<int> loadQueueIds() {
    final raw = _stats.get('queueIds');
    if (raw is! List) return <int>[];
    return raw.whereType<num>().map((num e) => e.toInt()).toList();
  }

  int get queueIndex {
    final raw = _stats.get('queueIndex');
    return raw is num ? raw.toInt() : 0;
  }

  Future<void> saveQueue(List<int> ids, int index) async {
    await _stats.put('queueIds', ids);
    await _stats.put('queueIndex', index);
  }

  List<String> loadRecentSearches() {
    final raw = _stats.get('recentSearches');
    if (raw is! List) return <String>[];
    return raw.map((dynamic e) => '$e').toList();
  }

  Future<void> saveRecentSearches(List<String> searches) =>
      _stats.put('recentSearches', searches);

  // ------------------------------------------------------------- equalizer

  Map<String, dynamic> getEqualizerState() {
    final raw = _settings.get('equalizer');
    if (raw is Map) {
      return raw.map((dynamic key, dynamic value) =>
          MapEntry<String, dynamic>('$key', value));
    }
    return <String, dynamic>{};
  }

  Future<void> saveEqualizerState(Map<String, dynamic> state) =>
      _settings.put('equalizer', state);

  // -------------------------------------------------------------- playlists

  List<Playlist> loadPlaylists() {
    final raw = _playlists.get('items');
    if (raw is! List) return <Playlist>[];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map(Playlist.fromMap)
        .toList();
  }

  Future<void> savePlaylists(List<Playlist> items) =>
      _playlists.put('items', items.map((Playlist p) => p.toMap()).toList());
}
