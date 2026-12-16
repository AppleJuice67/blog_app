import 'package:blog_app/screens/archive_screen.dart';
import 'package:flutter_test/flutter_test.dart';

ArchiveEntry e(int id, DateTime d) => ArchiveEntry(id: id, title: 'S$id', date: d);

void main() {
  test('groups newest first by year then month', () {
    final groups = groupArchive([
      e(1, DateTime(2025, 3, 2)),
      e(2, DateTime(2026, 12, 16)),
      e(3, DateTime(2026, 12, 1)),
      e(4, DateTime(2026, 1, 9)),
    ]);
    expect(groups.map((g) => '${g.year}-${g.month}'), ['2026-12', '2026-1', '2025-3']);
    expect(groups.first.entries.map((x) => x.id), [2, 3]);
  });

  test('same month in different years stays separate', () {
    final groups = groupArchive([e(1, DateTime(2025, 12, 5)), e(2, DateTime(2026, 12, 5))]);
    expect(groups.length, 2);
  });

  test('empty list gives no groups', () {
    expect(groupArchive([]), isEmpty);
  });
}
