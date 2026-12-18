import 'dart:async';

import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  final looks = <String, AppTheme>{};
  runZonedGuarded(() {
    looks.addAll({
      'RL Notes day': AppTheme.notebook,
      'RL Notes night': AppTheme.notebookNight,
      'Bugle day': AppTheme.bugle,
      'Bugle night': AppTheme.bugleNight,
    });
  }, (error, stack) {});

  for (final e in looks.entries) {
    test('${e.key}: text is readable', () {
      final t = e.value;
      expect(_contrast(t.ink, t.background), greaterThan(7));
      expect(_contrast(t.ink, t.surface), greaterThan(7));
      expect(_contrast(t.muted, t.background), greaterThan(4.5));
      expect(_contrast(t.onAccent, t.accent), greaterThan(4.5));
      expect(_contrast(t.accent, t.background), greaterThan(3));
    });
  }

  test('night flag and lookup', () {
    expect(AppTheme.of(AppThemeId.notebook).night, isFalse);
    expect(AppTheme.of(AppThemeId.notebook, night: true).night, isTrue);
    expect(AppTheme.of(AppThemeId.bugle, night: true).isBugle, isTrue);
  });

  test('night mode is saved and restored, separately from the theme', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ThemeController(prefs: prefs);
    expect(c.night, isFalse);
    c.setNight(true);
    expect(c.night, isTrue);
    expect(c.theme.night, isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(prefs.getBool(ThemeController.nightKey), isTrue);
    expect(prefs.getString(ThemeController.storageKey), isNull);

    SharedPreferences.setMockInitialValues({'app_night': true, 'app_theme': 'bugle'});
    final loaded = await ThemeController.load();
    expect(loaded.night, isTrue);
    expect(loaded.id, AppThemeId.bugle);
  });

  test('switching theme keeps night mode', () {
    final c = ThemeController(night: true);
    c.select(AppThemeId.bugle);
    expect(c.night, isTrue);
    expect(c.theme.night, isTrue);
  });
}
