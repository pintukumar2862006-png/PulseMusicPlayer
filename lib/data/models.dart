/// One audio file on the phone.
class Song {
  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.uri,
    this.path,
    required this.durationMs,
    this.albumId,
    this.dateAdded = 0,
    this.size = 0,
  });

  final int id;
  final String title;
  final String artist;
  final String album;
  final String uri;
  final String? path;
  final int durationMs;
  final int? albumId;
  final int dateAdded;
  final int size;

  Duration get duration => Duration(milliseconds: durationMs);

  /// Uppercase file extension such as FLAC, MP3, M4A.
  String get formatLabel {
    final source = path ?? uri;
    final dot = source.lastIndexOf('.');
    if (dot < 0 || dot == source.length - 1) return 'AUDIO';
    final ext = source.substring(dot + 1).toLowerCase();
    if (ext.length > 5) return 'AUDIO';
    return ext.toUpperCase();
  }

  /// Folder name the file lives in.
  String get folder {
    final p = path;
    if (p == null || p.isEmpty) return 'Unknown folder';
    final slash = p.lastIndexOf('/');
    if (slash <= 0) return 'Unknown folder';
    final parent = p.substring(0, slash);
    final up = parent.lastIndexOf('/');
    return up < 0 ? parent : parent.substring(up + 1);
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'uri': uri,
        'path': path,
        'durationMs': durationMs,
        'albumId': albumId,
        'dateAdded': dateAdded,
        'size': size,
      };

  factory Song.fromMap(Map<dynamic, dynamic> map) => Song(
        id: (map['id'] as num?)?.toInt() ?? 0,
        title: (map['title'] as String?) ?? 'Unknown title',
        artist: (map['artist'] as String?) ?? 'Unknown artist',
        album: (map['album'] as String?) ?? 'Unknown album',
        uri: (map['uri'] as String?) ?? '',
        path: map['path'] as String?,
        durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
        albumId: (map['albumId'] as num?)?.toInt(),
        dateAdded: (map['dateAdded'] as num?)?.toInt() ?? 0,
        size: (map['size'] as num?)?.toInt() ?? 0,
      );
}

/// A user made playlist.
class Playlist {
  Playlist({
    required this.id,
    required this.name,
    List<int>? songIds,
    this.createdAt = 0,
  }) : songIds = songIds ?? <int>[];

  final String id;
  String name;
  List<int> songIds;
  final int createdAt;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'name': name,
        'songIds': songIds,
        'createdAt': createdAt,
      };

  factory Playlist.fromMap(Map<dynamic, dynamic> map) => Playlist(
        id: (map['id'] as String?) ?? '',
        name: (map['name'] as String?) ?? 'Playlist',
        songIds: (map['songIds'] as List?)
                ?.map((dynamic e) => (e as num).toInt())
                .toList() ??
            <int>[],
        createdAt: (map['createdAt'] as num?)?.toInt() ?? 0,
      );
}
