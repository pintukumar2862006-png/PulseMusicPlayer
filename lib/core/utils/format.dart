/// Small text helpers used all over the app.

String formatDuration(Duration duration) {
  final int totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final int minutes = totalSeconds ~/ 60;
  final int seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

String formatDurationMs(int milliseconds) =>
    formatDuration(Duration(milliseconds: milliseconds));

String greetingFor(DateTime now) {
  final int hour = now.hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

String songCountLabel(int count) => count == 1 ? '1 song' : '$count songs';
