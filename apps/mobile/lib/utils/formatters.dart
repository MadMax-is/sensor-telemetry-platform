String _pad2(int value) => value.toString().padLeft(2, '0');

String formatTimestamp(DateTime? timestamp) {
  if (timestamp == null) return 'Never';
  return '${_pad2(timestamp.hour)}:${_pad2(timestamp.minute)}:${_pad2(timestamp.second)}';
}

String formatDateTime(DateTime? timestamp) {
  if (timestamp == null) return 'No data yet';
  return '${timestamp.year}-${_pad2(timestamp.month)}-${_pad2(timestamp.day)} '
      '${_pad2(timestamp.hour)}:${_pad2(timestamp.minute)}:${_pad2(timestamp.second)}';
}

String formatRelativeTime(DateTime? timestamp) {
  if (timestamp == null) return 'Never seen';
  final diff = DateTime.now().difference(timestamp);
  if (diff.inSeconds < 5) return 'Just now';
  if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}
