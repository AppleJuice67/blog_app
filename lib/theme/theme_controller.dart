import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

/// Holds the active theme and remembers the reader's choice between visits.
class ThemeController extends ChangeNotifier {
  ThemeController({
    AppThemeId initial = AppThemeId.notebook,
    SharedPreferences? prefs,
  }) : _id = initial,
       // ignore: prefer_initializing_formals
       _prefs = prefs;

  /// Where the choice is stored.
  static const storageKey = 'app_theme';

  /// Loads the saved theme (Notebook when nothing is saved or storage is
  /// unavailable, so a storage problem never blocks the app).
  static Future<ThemeController> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return ThemeController(
        initial: AppThemeId.fromName(prefs.getString(storageKey)),
        prefs: prefs,
      );
    } catch (error) {
      debugPrint('Could not read the saved theme: $error');
      return ThemeController();
    }
  }

  final SharedPreferences? _prefs;
  AppThemeId _id;

  AppThemeId get id => _id;
  AppTheme get theme => AppTheme.of(_id);

  /// Set by the app shell to play a transition. It must call `apply` to
  /// actually switch (at the moment that suits the animation).
  Future<void> Function(AppThemeId target, VoidCallback apply)? transitionHook;

  void select(AppThemeId id) {
    if (id == _id) return;
    final hook = transitionHook;
    if (hook == null) {
      _apply(id);
    } else {
      hook(id, () => _apply(id));
    }
  }

  void _apply(AppThemeId id) {
    if (id == _id) return;
    _id = id;
    notifyListeners();
    _prefs?.setString(storageKey, id.name).catchError((Object error) {
      debugPrint('Could not save the theme: $error');
      return false;
    });
  }
}
