import 'package:intl/intl.dart';

import 'server_time.dart';

/// One month of entries in the journal index, newest first.
class JournalMonth {
  JournalMonth(this.label, this.entries);

  final String label;
  final List<Map<String, dynamic>> entries;
}

/// Groups stories by the month they were written, in the reader's local time.
/// Keeps the order it is given (newest first from the database). Stories with
/// no date go in an "Undated" group at the end.
List<JournalMonth> groupByMonth(List<Map<String, dynamic>> rows) {
  final months = <String, List<Map<String, dynamic>>>{};
  final undated = <Map<String, dynamic>>[];
  final format = DateFormat('MMMM yyyy');
  for (final row in rows) {
    final created = row['created_at'] as String?;
    if (created == null) {
      undated.add(row);
      continue;
    }
    final label = format.format(parseServerTime(created));
    months.putIfAbsent(label, () => []).add(row);
  }
  return [
    for (final e in months.entries) JournalMonth(e.key, e.value),
    if (undated.isNotEmpty) JournalMonth('Undated', undated),
  ];
}
