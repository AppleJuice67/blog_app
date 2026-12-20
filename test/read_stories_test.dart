import 'package:blog_app/utils/read_stories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ReadStories.ids.value = const [];
  });

  test('marking a story remembers it once and saves it', () async {
    ReadStories.mark(4);
    ReadStories.mark(4);
    ReadStories.mark(2);
    expect(ReadStories.ids.value, [4, 2]);
    expect(ReadStories.has(4), isTrue);
    expect(ReadStories.has(5), isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('read_stories'), ['4', '2']);
  });

  test('load reads saved ids and skips junk', () async {
    SharedPreferences.setMockInitialValues({
      'read_stories': ['5', 'x', '2'],
    });
    await ReadStories.load();
    expect(ReadStories.ids.value, [5, 2]);
  });

  test('keeps only the newest ids past the cap', () {
    for (var i = 0; i < ReadStories.cap + 5; i++) {
      ReadStories.mark(i);
    }
    expect(ReadStories.ids.value.length, ReadStories.cap);
    expect(ReadStories.has(0), isFalse);
    expect(ReadStories.has(ReadStories.cap + 4), isTrue);
  });
}
