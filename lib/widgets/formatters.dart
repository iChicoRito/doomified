import 'package:doomscroll_bindings/bindings.dart';

/// Days in a row, ending today, with any short-video feed time.
int computeStreakDays(AnalyticsSummaryDto? summary) {
  if (summary == null) return 0;
  var streak = 0;
  for (var i = summary.dailySeries.length - 1; i >= 0; i--) {
    if (summary.dailySeries[i].feedMs <= BigInt.zero) break;
    streak++;
  }
  return streak;
}

/// Local calendar day as `YYYY-MM-DD`.
String formatLocalDay(DateTime time) =>
    '${time.year.toString().padLeft(4, '0')}-'
    '${time.month.toString().padLeft(2, '0')}-'
    '${time.day.toString().padLeft(2, '0')}';

String formatDurationMs(int ms) {
  if (ms <= 0) return '0m';
  final totalSeconds = (ms / 1000).round();
  if (totalSeconds < 60) return '${totalSeconds}s';
  final totalMinutes = totalSeconds ~/ 60;
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours > 0) {
    return minutes > 0 ? '${hours}h ${minutes}m' : '${hours}h';
  }
  return '${minutes}m';
}

String formatSessionTimestamp(int epochMs) {
  if (epochMs <= 0) return 'Just now';
  final dt = DateTime.fromMillisecondsSinceEpoch(epochMs).toLocal();
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[dt.month - 1]} ${dt.day}, $hh:$mm';
}
