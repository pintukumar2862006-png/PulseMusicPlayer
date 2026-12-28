import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/models.dart';
import '../data/pulse_store.dart';

/// User playlists, stored locally.
class PlaylistsController extends ChangeNotifier {
  PlaylistsController(this.store) {
    _items = store.loadPlaylists();
  }

  final PulseStore store;
  late List<Playlist> _items;

  List<Playlist> get playlists => List<Playlist>.unmodifiable(_items);

  Playlist? byId(String id) {
    for (final Playlist playlist in _items) {
      if (playlist.id == id) return playlist;
    }
    return null;
  }

  Future<void> _save() async {
    await store.savePlaylists(_items);
    notifyListeners();
  }

  Future<Playlist> create(String name, {List<int>? songIds}) async {
    final Playlist playlist = Playlist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim().isEmpty ? 'New playlist' : name.trim(),
      songIds: songIds,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    _items.add(playlist);
    await _save();
    return playlist;
  }

  Future<void> rename(String id, String name) async {
    final Playlist? playlist = byId(id);
    if (playlist == null) return;
    playlist.name = name.trim().isEmpty ? playlist.name : name.trim();
    await _save();
  }

  Future<void> remove(String id) async {
    _items.removeWhere((Playlist playlist) => playlist.id == id);
    await _save();
  }

  Future<void> addSongs(String id, List<int> songIds) async {
    final Playlist? playlist = byId(id);
    if (playlist == null) return;
    for (final int songId in songIds) {
      if (!playlist.songIds.contains(songId)) playlist.songIds.add(songId);
    }
    await _save();
  }

  Future<void> removeSongAt(String id, int index) async {
    final Playlist? playlist = byId(id);
    if (playlist == null) return;
    if (index < 0 || index >= playlist.songIds.length) return;
    playlist.songIds.removeAt(index);
    await _save();
  }

  Future<void> reorder(String id, int oldIndex, int newIndex) async {
    final Playlist? playlist = byId(id);
    if (playlist == null) return;
    if (oldIndex < 0 || oldIndex >= playlist.songIds.length) return;
    int target = newIndex;
    if (target > oldIndex) target -= 1;
    target = target.clamp(0, playlist.songIds.length - 1);
    final int songId = playlist.songIds.removeAt(oldIndex);
    playlist.songIds.insert(target, songId);
    await _save();
  }

  /// Write the playlist as an .m3u file and return its path.
  Future<String?> exportM3U(Playlist playlist, List<Song> songs) async {
    try {
      final Directory dir = await getApplicationDocumentsDirectory();
      final String safe =
          playlist.name.replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '').trim();
      final File file = File(
        p.join(dir.path, '${safe.isEmpty ? 'pulse_playlist' : safe}.m3u'),
      );
      final List<String> lines = <String>[
        '#EXTM3U',
        '#PLAYLIST:${playlist.name}',
      ];
      for (final Song song in songs) {
        lines.add('#EXTINF:${song.durationMs ~/ 1000},${song.artist} - ${song.title}');
        lines.add(song.path ?? song.uri);
      }
      await file.writeAsString(lines.join('\n'));
      return file.path;
    } catch (error) {
      return null;
    }
  }

  Future<void> shareM3U(Playlist playlist, List<Song> songs) async {
    final String? path = await exportM3U(playlist, songs);
    if (path == null) return;
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(path, mimeType: 'audio/x-mpegurl')],
        subject: playlist.name,
      ),
    );
  }

  /// Save every playlist to a JSON file and open the share sheet.
  Future<bool> shareBackup() async {
    try {
      final Directory dir = await getApplicationDocumentsDirectory();
      final File file =
          File(p.join(dir.path, 'pulse_playlists_backup.json'));
      await file.writeAsString(
        jsonEncode(_items.map((Playlist p) => p.toMap()).toList()),
      );
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path, mimeType: 'application/json')],
          subject: 'Pulse playlist backup',
        ),
      );
      return true;
    } catch (error) {
      return false;
    }
  }

  /// Read a backup file and add its playlists back. Returns how many were added.
  Future<int> restoreBackup() async {
    try {
      final PlatformFile? picked = await FilePicker.pickFile(
        dialogTitle: 'Pick a Pulse backup',
        type: FileType.custom,
        allowedExtensions: <String>['json'],
      );
      if (picked == null || picked.path == null) return 0;
      final dynamic raw = jsonDecode(await File(picked.path!).readAsString());
      if (raw is! List) return 0;
      int added = 0;
      for (final dynamic item in raw) {
        if (item is Map) {
          final Playlist playlist = Playlist.fromMap(item);
          if (playlist.id.isEmpty) continue;
          _items.removeWhere((Playlist p) => p.id == playlist.id);
          _items.add(playlist);
          added++;
        }
      }
      await _save();
      return added;
    } catch (error) {
      return 0;
    }
  }

  /// Read an .m3u file and match its entries against the local library.
  Future<Playlist?> importM3U(List<Song> library) async {
    try {
      final PlatformFile? picked = await FilePicker.pickFile(
        dialogTitle: 'Pick a playlist file',
        type: FileType.custom,
        allowedExtensions: <String>['m3u', 'm3u8'],
      );
      if (picked == null || picked.path == null) return null;
      final String text = await File(picked.path!).readAsString();
      final Map<String, int> byPath = <String, int>{};
      final Map<String, int> byName = <String, int>{};
      for (final Song song in library) {
        if (song.path != null) byPath[song.path!] = song.id;
        byName[p.basename(song.path ?? song.uri).toLowerCase()] = song.id;
      }
      String name = p.basenameWithoutExtension(picked.name);
      final List<int> ids = <int>[];
      for (final String raw in text.split('\n')) {
        final String line = raw.trim();
        if (line.isEmpty) continue;
        if (line.startsWith('#PLAYLIST:')) {
          final String value = line.substring('#PLAYLIST:'.length).trim();
          if (value.isNotEmpty) name = value;
          continue;
        }
        if (line.startsWith('#')) continue;
        final int? id =
            byPath[line] ?? byName[p.basename(line).toLowerCase()];
        if (id != null && !ids.contains(id)) ids.add(id);
      }
      if (ids.isEmpty) return null;
      final Playlist created = await create(name, songIds: ids);
      return created;
    } catch (error) {
      return null;
    }
  }
}
