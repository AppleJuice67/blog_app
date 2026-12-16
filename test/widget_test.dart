import 'package:blog_app/utils/read_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('readMinutes', () {
    test('never returns less than one minute', () {
      expect(readMinutes(''), greaterThanOrEqualTo(1));
      expect(readMinutes('short'), greaterThanOrEqualTo(1));
    });

    test('grows with the length of the story', () {
      final long = List.filled(1200, 'word').join(' ');
      expect(readMinutes(long), greaterThan(readMinutes('word ' * 100)));
    });
  });
}
