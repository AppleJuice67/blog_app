import 'package:blog_app/utils/journal_groups.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('groups stories by month and keeps their order', () {
    final groups = groupByMonth([
      {'id': 5, 'created_at': '2026-12-18T12:27:53+00:00'},
      {'id': 4, 'created_at': '2026-12-16T10:00:00+00:00'},
      {'id': 2, 'created_at': '2026-11-03T13:19:57+00:00'},
      {'id': 9, 'created_at': null},
    ]);
    expect(groups.map((g) => g.label), [
      'December 2026',
      'November 2026',
      'Undated',
    ]);
    expect(groups.first.entries.map((e) => e['id']), [5, 4]);
    expect(groups[1].entries.single['id'], 2);
    expect(groups.last.entries.single['id'], 9);
  });

  test('no stories gives no groups', () {
    expect(groupByMonth([]), isEmpty);
  });
}
