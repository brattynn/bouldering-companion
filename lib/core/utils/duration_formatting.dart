/// Visits shouldn't run (or be logged) longer than this — a generous upper
/// bound for a single gym session, and a backstop against a forgotten timer
/// counting for days.
const maxVisitDurationMinutes = 6 * 60;

/// Formats a duration given in minutes as e.g. "1h 23m", "45m", or "2h".
String formatDurationMinutes(int minutes) {
  final hours = minutes ~/ 60;
  final mins = minutes % 60;
  if (hours == 0) return '${mins}m';
  if (mins == 0) return '${hours}h';
  return '${hours}h ${mins}m';
}

/// Stopwatch-style "H:MM:SS" / "MM:SS" for a live-ticking elapsed timer.
String formatStopwatch(Duration elapsed) {
  final hours = elapsed.inHours;
  final minutes = elapsed.inMinutes.remainder(60);
  final seconds = elapsed.inSeconds.remainder(60);
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours == 0) return '$mm:$ss';
  return '$hours:$mm:$ss';
}
