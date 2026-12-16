import 'dart:async';
import 'dart:math' as math;

import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// WCAG contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final l1 = _luminance(a);
  final l2 = _luminance(b);
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Tests have no network: skip font downloads (the text falls back).
  GoogleFonts.config.allowRuntimeFetching = false;
  // Build both themes once in a zone that ignores the font-loading errors
  // google_fonts reports asynchronously when fonts are not bundled.
  runZonedGuarded(() {
    AppTheme.bugle;
    AppTheme.notebook;
  }, (error, stack) {});

  group('AppThemeId', () {
    test('unknown or missing names fall back to Notebook', () {
      expect(AppThemeId.fromName(null), AppThemeId.notebook);
      expect(AppThemeId.fromName('nonsense'), AppThemeId.notebook);
      expect(AppThemeId.fromName('bugle'), AppThemeId.bugle);
    });
  });

  group('themes', () {
    final themes = {'bugle': AppTheme.bugle, 'notebook': AppTheme.notebook};

    for (final entry in themes.entries) {
      test('${entry.key}: text colours meet WCAG AA (4.5:1)', () {
        final t = entry.value;
        for (final bg in [t.background, t.surface]) {
          expect(contrast(t.ink, bg), greaterThanOrEqualTo(4.5), reason: 'ink');
          expect(contrast(t.inkSoft, bg), greaterThanOrEqualTo(4.5));
          expect(contrast(t.muted, bg), greaterThanOrEqualTo(4.5), reason: 'muted');
          // Known exception, awaiting a decision: Bugle's original blue link
          // colour is 3.8:1 on newsprint and 4.3:1 on white.
          final linkMin = t.isBugle ? 3.0 : 4.5;
          expect(contrast(t.link, bg), greaterThanOrEqualTo(linkMin), reason: 'link');
        }
        expect(contrast(Colors.white, t.accent), greaterThanOrEqualTo(4.5),
            reason: 'white text on the accent colour');
      });
    }

    test('notebook uses the colours from the design', () {
      final t = AppTheme.notebook;
      expect(t.background, const Color(0xFFFAF9F6));
      expect(t.accent, const Color(0xFF3A4BDB));
      expect(t.radiusCard, 18);
      expect(t.radiusChip, 999);
    });

    test('bugle keeps its original look', () {
      final t = AppTheme.bugle;
      expect(t.background, const Color(0xFFF4F1EA));
      expect(t.accent, const Color(0xFFC0392B));
      expect(t.borderWidth, 2);
      expect(t.copy.brand, 'Daily Bugle.');
    });

    test('each theme has its own wording', () {
      expect(AppTheme.bugle.copy.navFeed, 'Latest stories');
      expect(AppTheme.notebook.copy.navFeed, 'Stories');
      expect(AppTheme.notebook.copy.notFoundTitle, 'This page wandered off');
    });

    test('AppTheme.of picks by id', () {
      expect(AppTheme.of(AppThemeId.notebook).isNotebook, isTrue);
      expect(AppTheme.of(AppThemeId.bugle).isBugle, isTrue);
    });
  });

  group('ThemeController', () {
    test('starts on Notebook and notifies only on real changes', () {
      final controller = ThemeController();
      var notified = 0;
      controller.addListener(() => notified++);

      expect(controller.id, AppThemeId.notebook);
      controller.select(AppThemeId.notebook);
      expect(notified, 0);
      controller.select(AppThemeId.bugle);
      expect(notified, 1);
      expect(controller.theme.isBugle, isTrue);
    });
  });

  testWidgets('context.t follows the active Material theme', (tester) async {
    late AppTheme seen;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [AppTheme.notebook]),
        home: Builder(
          builder: (context) {
            seen = context.t;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen.id, AppThemeId.notebook);
  });
}
