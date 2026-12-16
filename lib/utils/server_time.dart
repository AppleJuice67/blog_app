/// Parses a timestamp from Supabase into the reader's local time.
///
/// `timestamp without time zone` columns come back without a "Z", which
/// Dart would read as local time. They are stored in UTC, so mark them as
/// such before converting.
DateTime parseServerTime(String value) {
  final hasZone = RegExp(r'(Z|[+-]\d\d(:?\d\d)?)$').hasMatch(value);
  return DateTime.parse(hasZone ? value : '${value}Z').toLocal();
}

/// Short, friendly age such as "just now", "5 min ago" or "Dec 16".
String timeAgo(DateTime time, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(time);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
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
  final base = '${months[time.month - 1]} ${time.day}';
  return time.year == (now ?? DateTime.now()).year
      ? base
      : '$base, ${time.year}';
}
