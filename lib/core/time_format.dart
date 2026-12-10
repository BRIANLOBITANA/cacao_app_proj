/// Formats [timestamp] relative to [now] (e.g. "Just now", "15m ago", "2h ago").
String formatRelativeTime(DateTime timestamp, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final diff = reference.difference(timestamp);
  if (diff.isNegative || diff.inSeconds < 60) {
    return 'Just now';
  }
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes}m ago';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours}h ago';
  }
  if (diff.inDays < 7) {
    return '${diff.inDays}d ago';
  }
  final weeks = diff.inDays ~/ 7;
  if (diff.inDays < 30) {
    return '${weeks}w ago';
  }
  final y = timestamp.year.toString().padLeft(4, '0');
  final m = timestamp.month.toString().padLeft(2, '0');
  final d = timestamp.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}
