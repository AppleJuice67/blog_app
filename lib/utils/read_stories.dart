import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stories this browser has opened, so cards can show a small "Read" mark.
/// Kept only on the visitor's own device; nothing is sent anywhere.
class ReadStories {
  ReadStories._();

  static const _key = 'read_stories';

  /// Oldest entries are dropped past this many, so the list stays small.
  static const cap = 200;

  static final ValueNotifier<List<int>> ids = ValueNotifier(const []);

  static bool has(int id) => ids.value.contains(id);

  static Future<void> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getStringList(_key);
      if (saved == null) return;
      ids.value = List.unmodifiable(
        saved.map(int.tryParse).whereType<int>().toList(),
      );
    } catch (_) {}
  }

  static void mark(int id) {
    if (has(id)) return;
    final next = [...ids.value, id];
    if (next.length > cap) next.removeRange(0, next.length - cap);
    ids.value = List.unmodifiable(next);
    // Save whatever is current when the write happens, so a quick second
    // mark can never be overwritten by an older list.
    SharedPreferences.getInstance()
        .then((p) => p.setStringList(_key, [for (final e in ids.value) '$e']))
        .catchError((_) => false);
  }
}
