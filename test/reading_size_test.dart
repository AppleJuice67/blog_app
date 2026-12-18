import 'package:blog_app/utils/reading_size.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'text size steps up and down, stops at the ends, and is remembered',
    () async {
      SharedPreferences.setMockInitialValues({});
      ReadingSize.scale.value = 1.0;

      ReadingSize.bigger();
      expect(ReadingSize.scale.value, 1.15);
      ReadingSize.bigger();
      ReadingSize.bigger();
      expect(ReadingSize.scale.value, 1.3);
      expect(ReadingSize.canGrow, isFalse);

      for (var i = 0; i < 6; i++) {
        ReadingSize.smaller();
      }
      expect(ReadingSize.scale.value, 0.9);
      expect(ReadingSize.canShrink, isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 20));
      ReadingSize.scale.value = 1.0;
      await ReadingSize.load();
      expect(ReadingSize.scale.value, 0.9);
    },
  );
}
