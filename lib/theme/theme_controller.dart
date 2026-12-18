import 'dart:ui' show PlatformDispatcher, Brightness, Offset;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

/// Holds the active theme and night mode, and remembers the reader's choices
/// between visits.
class ThemeController extends ChangeNotifier {
  ThemeController({
    AppThemeId initial = AppThemeId.notebook,
    bool night = false,
    SharedPreferences? prefs,
  }) : _id = initial,
       _night = night,
       // ignore: prefer_initializing_formals
       _prefs = prefs;

  /// Where the choices are stored.
  static const storageKey = 'app_theme';
  static const nightKey = 'app_night';

  /// Loads the saved theme (Notebook when nothing is saved or storage is
  /// unavailable, so a storage problem never blocks the app). Night mode
  /// follows the device's dark setting until the reader picks one.
  static Future<ThemeController> load() async {
    final systemNight =
        PlatformDispatcher.instance.platformBrightness == Brightness.dark;
    try {
      final prefs = await SharedPreferences.getInstance();
      return ThemeController(
        initial: AppThemeId.fromName(prefs.getString(storageKey)),
        night: prefs.getBool(nightKey) ?? systemNight,
        prefs: prefs,
      );
    } catch (error) {
      debugPrint('Could not read the saved theme: $error');
      return ThemeController(night: systemNight);
    }
  }

  final SharedPreferences? _prefs;
  AppThemeId _id;
  bool _night;

  AppThemeId get id => _id;
  bool get night => _night;
  AppTheme get theme => AppTheme.of(_id, night: _night);

  /// Set by the app shell to play a transition. It must call `apply` to
  /// actually switch (at the moment that suits the animation).
  Future<void> Function(AppThemeId target, VoidCallback apply)? transitionHook;

  /// Same idea for night mode. [origin] is the middle of the toggle button on
  /// screen, where a circular reveal starts.
  Future<void> Function(bool night, Offset? origin, VoidCallback apply)?
  nightHook;

  void select(AppThemeId id) {
    if (id == _id) return;
    final hook = transitionHook;
    if (hook == null) {
      _apply(id);
    } else {
      hook(id, () => _apply(id));
    }
  }

  void toggleNight({Offset? origin}) => setNight(!_night, origin: origin);

  void setNight(bool value, {Offset? origin}) {
    if (value == _night) return;
    final hook = nightHook;
    if (hook == null) {
      _applyNight(value);
    } else {
      hook(value, origin, () => _applyNight(value));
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

  void _applyNight(bool value) {
    if (value == _night) return;
    _night = value;
    notifyListeners();
    _prefs?.setBool(nightKey, value).catchError((Object error) {
      debugPrint('Could not save night mode: $error');
      return false;
    });
  }
}
