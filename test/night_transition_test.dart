import 'dart:async';

import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/theme/theme_controller.dart';
import 'package:blog_app/theme/theme_transition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(ThemeController c, {bool reduceMotion = false}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: ThemeTransitionHost(controller: c, speed: 0.05, child: child!),
  ),
  home: ListenableBuilder(
    listenable: c,
    builder: (_, _) =>
        Scaffold(body: Center(child: Text('night:${c.night}'))),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  runZonedGuarded(() {
    AppTheme.bugle;
    AppTheme.bugleNight;
    AppTheme.notebook;
    AppTheme.notebookNight;
  }, (error, stack) {});
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final id in AppThemeId.values) {
    testWidgets('${id.name}: night reveal plays, switches, then clears', (
      tester,
    ) async {
      final c = ThemeController(initial: id);
      await tester.pumpWidget(_app(c));

      await tester.runAsync(() async {
        c.setNight(true, origin: const Offset(100, 30));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      expect(c.night, isTrue, reason: 'new look is applied under the reveal');
      expect(find.byKey(const Key('night-reveal')), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 20));
      await tester.pumpAndSettle();
      // The capture ran in real time, so let its follow-up run before the
      // final frame.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      expect(find.byKey(const Key('night-reveal')), findsNothing);
      expect(find.text('night:true'), findsOneWidget);
    });
  }

  testWidgets('reduced motion: night mode switches at once', (tester) async {
    final c = ThemeController();
    await tester.pumpWidget(_app(c, reduceMotion: true));
    c.setNight(true);
    await tester.pump();
    expect(c.night, isTrue);
    expect(find.byKey(const Key('night-reveal')), findsNothing);
  });
}
