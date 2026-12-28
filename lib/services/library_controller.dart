import 'package:flutter/foundation.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/models.dart';
import '../data/pulse_store.dart';

enum LibrarySort { title, dateAdded, duration }

enum ScanOutcome { success, denied, permanentlyDenied, empty, failed }

/// Owns the song library: scanning, sorting, play counts, favourites and
/// recently played history.
class LibraryController extends ChangeNotifier {
  LibraryController(this.store);

  final PulseStore store;
  final OnAudioQuery _query = OnAudioQuery();

  List<Song> songs = <Song>[];
  Map<int, int> playCounts = <int, int>{};
  Set<int> favourites = <int>{};
  List<int> history = <int>[];

  bool scanning = false;
  bool loaded = false;
  int scanned = 0;
  int total = 0;
  String? error;
  LibrarySort sort = LibrarySort.title;

  Future<void> loadCache() async {
    songs = store.loadSongs();
    playCounts = store.loadPlayCounts();
    favourites = store.loadFavourites().toSet();
    history = store.loadHistory();
    loaded = true;
    notifyListeners();
  }

  Future<ScanOutcome> scan() async {
    if (scanning) return ScanOutcome.success;
    scanning = true;
    scanned = 0;
    total = 0;
    error = null;
    notifyListeners();

    try {
      final permission = await _ensurePermission();
      if (permission != ScanOutcome.success) {
        scanning = false;
        notifyListeners();
        return permission;
      }

      final models = await _query.querySongs(
        sortType: SongSortType.DATE_ADDED,
        orderType: OrderType.DESC_OR_GREATER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      total = models.length;
      final bool hideShort = store.hideShortAudio;
      final List<String> folders = store.scanFolders;
      final List<Song> next = <Song>[];
      final Set<int> seen = <int>{};

      for (final SongModel model in models) {
        scanned++;
        if (scanned % 150 == 0) notifyListeners();

        final int duration = model.duration ?? 0;
        if (duration <= 0) continue;
        if (hideShort && duration < 30000) continue;
        if (!seen.add(model.id)) continue;

        final String path = model.data;
        if (folders.isNotEmpty &&
            !folders.any((String folder) => path.startsWith(folder))) {
          continue;
        }

        final String rawTitle = model.title.trim();
        next.add(
          Song(
            id: model.id,
            title: (rawTitle.isEmpty || rawTitle == '<unknown>')
                ? model.displayNameWOExt
                : rawTitle,
            artist: _clean(model.artist, 'Unknown artist'),
            album: _clean(model.album, 'Unknown album'),
            uri: model.uri ?? 'content://media/external/audio/media/${model.id}',
            path: path,
            durationMs: duration,
            albumId: model.albumId,
            dateAdded: model.dateAdded ?? 0,
            size: model.size,
          ),
        );
      }

      songs = next;
      await store.saveSongs(songs);
      scanning = false;
      notifyListeners();
      return songs.isEmpty ? ScanOutcome.empty : ScanOutcome.success;
    } catch (exception) {
      error = '$exception';
      scanning = false;
      notifyListeners();
      return ScanOutcome.failed;
    }
  }

  String _clean(String? value, String fallback) {
    final String text = (value ?? '').trim();
    if (text.isEmpty || text == '<unknown>') return fallback;
    return text;
  }

  Future<ScanOutcome> _ensurePermission() async {
    final PermissionStatus audio = await Permission.audio.status;
    if (audio.isGranted) return ScanOutcome.success;
    final PermissionStatus storage = await Permission.storage.status;
    if (storage.isGranted) return ScanOutcome.success;

    final Map<Permission, PermissionStatus> results =
        await <Permission>[Permission.audio, Permission.storage].request();
    final bool granted =
        results.values.any((PermissionStatus status) => status.isGranted);
    if (granted) return ScanOutcome.success;
    final bool blocked =
        results.values.any((PermissionStatus status) => status.isPermanentlyDenied);
    return blocked ? ScanOutcome.permanentlyDenied : ScanOutcome.denied;
  }

  // ---------------------------------------------------------------- sorting

  void setSort(LibrarySort value) {
    sort = value;
    notifyListeners();
  }

  List<Song> get sortedSongs {
    final List<Song> list = List<Song>.of(songs);
    switch (sort) {
      case LibrarySort.title:
        list.sort((Song a, Song b) =>
            a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case LibrarySort.dateAdded:
        list.sort((Song a, Song b) => b.dateAdded.compareTo(a.dateAdded));
      case LibrarySort.duration:
        list.sort((Song a, Song b) => b.durationMs.compareTo(a.durationMs));
    }
    return list;
  }

  // -------------------------------------------------------------- groupings

  Map<String, List<Song>> get albums {
    final Map<String, List<Song>> map = <String, List<Song>>{};
    for (final Song song in songs) {
      map.putIfAbsent(song.album, () => <Song>[]).add(song);
    }
    return map;
  }

  Map<String, List<Song>> get artists {
    final Map<String, List<Song>> map = <String, List<Song>>{};
    for (final Song song in songs) {
      map.putIfAbsent(song.artist, () => <Song>[]).add(song);
    }
    return map;
  }

  Map<String, List<Song>> get folders {
    final Map<String, List<Song>> map = <String, List<Song>>{};
    for (final Song song in songs) {
      map.putIfAbsent(song.folder, () => <Song>[]).add(song);
    }
    return map;
  }

  List<String> sortedKeys(Map<String, List<Song>> map) =>
      map.keys.toList()..sort((String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()));

  // ------------------------------------------------------------ home lists

  List<Song> get mostPlayed {
    final List<Song> played =
        songs.where((Song s) => (playCounts[s.id] ?? 0) > 0).toList();
    played.sort((Song a, Song b) =>
        (playCounts[b.id] ?? 0).compareTo(playCounts[a.id] ?? 0));
    return played;
  }

  List<Song> get smartMix {
    final List<Song> played = mostPlayed;
    if (played.isNotEmpty) return played.take(30).toList();
    return sortedSongs.take(30).toList();
  }

  List<Song> get recentlyPlayed {
    final Map<int, Song> byId = <int, Song>{
      for (final Song song in songs) song.id: song,
    };
    final List<Song> out = <Song>[];
    for (final int id in history) {
      final Song? song = byId[id];
      if (song != null) out.add(song);
      if (out.length >= 12) break;
    }
    return out;
  }

  List<Song> get favouriteSongs =>
      sortedSongs.where((Song s) => favourites.contains(s.id)).toList();

  Song? byId(int id) {
    for (final Song song in songs) {
      if (song.id == id) return song;
    }
    return null;
  }

  // ---------------------------------------------------------------- stats

  void onPlayRecorded(int songId) {
    playCounts[songId] = (playCounts[songId] ?? 0) + 1;
    history.remove(songId);
    history.insert(0, songId);
    if (history.length > 120) {
      history = history.sublist(0, 120);
    }
    store.savePlayCounts(playCounts);
    store.saveHistory(history);
    notifyListeners();
  }

  bool isFavourite(int songId) => favourites.contains(songId);

  Future<void> toggleFavourite(int songId) async {
    if (!favourites.add(songId)) {
      favourites.remove(songId);
    }
    notifyListeners();
    await store.saveFavourites(favourites.toList());
  }

  void removeSong(int songId) {
    songs.removeWhere((Song s) => s.id == songId);
    favourites.remove(songId);
    history.remove(songId);
    store.saveSongs(songs);
    store.saveFavourites(favourites.toList());
    store.saveHistory(history);
    notifyListeners();
  }
}
