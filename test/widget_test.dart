import 'package:flutter_test/flutter_test.dart';
import 'package:pulse/core/utils/format.dart';
import 'package:pulse/features/player/lyrics_screen.dart';

void main() {
  test('formatDuration pads seconds', () {
    expect(formatDuration(const Duration(seconds: 5)), '0:05');
    expect(formatDuration(const Duration(minutes: 3, seconds: 48)), '3:48');
    expect(formatDuration(const Duration(minutes: 12)), '12:00');
  });

  test('parseLyrics reads timed .lrc lines and sorts them', () {
    const String raw = '[00:12.50]Second line\n'
        '[00:05.00]First line\n'
        '[00:20.00]Third line\n';
    final Lyrics lyrics = parseLyrics(raw);
    expect(lyrics.timed, isTrue);
    expect(lyrics.lines.length, 3);
    expect(lyrics.lines.first.text, 'First line');
    expect(lyrics.lines.first.time, const Duration(seconds: 5));
    expect(lyrics.lines.last.text, 'Third line');
  });

  test('parseLyrics falls back to plain text', () {
    const String raw = 'Just a line\nAnd another line\n';
    final Lyrics lyrics = parseLyrics(raw);
    expect(lyrics.timed, isFalse);
    expect(lyrics.lines.length, 2);
    expect(lyrics.lines.first.time, isNull);
  });
}
