import 'package:flutter/services.dart';

import '../data/models.dart';

/// Reads the phone's audio library straight from Android's MediaStore
/// through the small platform channel in MainActivity.kt.
class MediaScanner {
  MediaScanner._();

  static const MethodChannel _channel =
      MethodChannel('com.itsnopro.pulse/native');

  static Future<List<Song>> querySongs() async {
    final List<dynamic>? raw =
        await _channel.invokeMethod<List<dynamic>>('querySongs');
    if (raw == null) return <Song>[];

    final List<Song> songs = <Song>[];
    for (final dynamic item in raw) {
      if (item is! Map) continue;
      final Map<dynamic, dynamic> map = item;
      final int duration = (map['durationMs'] as num?)?.toInt() ?? 0;
      if (duration <= 0) continue;

      final String path = (map['path'] as String?) ?? '';
      final String display = (map['displayName'] as String?) ?? '';
      String title = ((map['title'] as String?) ?? '').trim();
      if (title.isEmpty || title == '<unknown>') {
        final int dot = display.lastIndexOf('.');
        title = dot > 0 ? display.substring(0, dot) : display;
      }

      songs.add(
        Song(
          id: (map['id'] as num?)?.toInt() ?? 0,
          title: title.isEmpty ? 'Unknown title' : title,
          artist: _clean(map['artist'], 'Unknown artist'),
          album: _clean(map['album'], 'Unknown album'),
          uri: (map['uri'] as String?) ?? '',
          path: path.isEmpty ? null : path,
          durationMs: duration,
          albumId: (map['albumId'] as num?)?.toInt(),
          dateAdded: (map['dateAdded'] as num?)?.toInt() ?? 0,
          size: (map['size'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return songs;
  }

  /// Album artwork for one song, as JPEG bytes, or null when there is none.
  static Future<Uint8List?> queryArtwork(int songId, {int size = 400}) async {
    try {
      return await _channel.invokeMethod<Uint8List>(
        'queryArtwork',
        <String, dynamic>{'songId': songId, 'size': size},
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static String _clean(dynamic value, String fallback) {
    final String text = (value is String ? value : '').trim();
    if (text.isEmpty || text == '<unknown>') return fallback;
    return text;
  }
}
