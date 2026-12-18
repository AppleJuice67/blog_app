import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The reader's chosen text size for stories, remembered between visits.
/// A multiplier on the normal body size.
class ReadingSize {
  ReadingSize._();

  static const _key = 'reading_scale';
  static const steps = [0.9, 1.0, 1.15, 1.3];

  static final ValueNotifier<double> scale = ValueNotifier(1.0);

  static Future<void> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getDouble(_key);
      if (saved != null && steps.contains(saved)) scale.value = saved;
    } catch (_) {}
  }

  static bool get canGrow => scale.value < steps.last;
  static bool get canShrink => scale.value > steps.first;

  static void bigger() => _move(1);
  static void smaller() => _move(-1);

  static void _move(int by) {
    final i = steps.indexOf(scale.value) + by;
    if (i < 0 || i >= steps.length) return;
    scale.value = steps[i];
    SharedPreferences.getInstance()
        .then((p) => p.setDouble(_key, scale.value))
        .catchError((_) => false);
  }
}
