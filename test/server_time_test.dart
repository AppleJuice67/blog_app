import 'package:blog_app/utils/server_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseServerTime', () {
    test('treats timestamps without a zone as UTC', () {
      final parsed = parseServerTime('2026-12-16T11:46:24.89873');
      expect(parsed.toUtc().hour, 11);
      expect(parsed.isUtc, isFalse); // converted to local time
    });

    test('keeps explicit offsets intact', () {
      final parsed = parseServerTime('2026-12-16T11:46:24+08:00');
      expect(parsed.toUtc().hour, 3);
    });
  });

  group('timeAgo', () {
    final now = DateTime(2026, 12, 16, 12);
    test('short ranges', () {
      expect(timeAgo(now, now: now), 'just now');
      expect(
        timeAgo(now.subtract(const Duration(minutes: 5)), now: now),
        '5 min ago',
      );
      expect(
        timeAgo(now.subtract(const Duration(hours: 3)), now: now),
        '3 h ago',
      );
    });

    test('older dates', () {
      expect(timeAgo(DateTime(2026, 12, 1), now: now), 'Dec 1');
      expect(timeAgo(DateTime(2025, 3, 9), now: now), 'Mar 9, 2025');
    });
  });
}
