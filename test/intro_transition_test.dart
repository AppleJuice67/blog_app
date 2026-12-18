import 'dart:async';

import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/theme/theme_controller.dart';
import 'package:blog_app/theme/theme_transition.dart';
import 'package:blog_app/utils/intro_gate.dart';
import 'package:blog_app/utils/session_flag_stub.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(
  ThemeController c, {
  bool intro = true,
  bool reduceMotion = false,
  bool Function()? gate,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: ThemeTransitionHost(
      controller: c,
      speed: 0.05,
      intro: intro,
      introGate: gate ?? () => true,
      child: child!,
    ),
  ),
  home: const Scaffold(body: Center(child: Text('home'))),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  runZonedGuarded(() {
    AppTheme.bugle;
    AppTheme.notebook;
    AppTheme.bugleNight;
    AppTheme.notebookNight;
  }, (error, stack) {});
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final overlays = {
    AppThemeId.notebook: const Key('ruled-veil'),
    AppThemeId.bugle: const Key('newspaper'),
  };

  for (final id in AppThemeId.values) {
    testWidgets(
      '${id.name}: the opening animation covers the first frame, then clears',
      (tester) async {
        final c = ThemeController(initial: id);
        await tester.pumpWidget(_app(c));
        // Already there on the very first frame, so the page never flashes.
        expect(find.byKey(overlays[id]!), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.byKey(overlays[id]!), findsNothing);
        expect(find.text('home'), findsOneWidget);
      },
    );

    testWidgets(
      '${id.name}: no opening animation when switched off or reduced',
      (tester) async {
        final c = ThemeController(initial: id);
        await tester.pumpWidget(_app(c, intro: false));
        expect(find.byKey(overlays[id]!), findsNothing);
        await tester.pumpWidget(_app(c, reduceMotion: true));
        expect(find.byKey(overlays[id]!), findsNothing);
      },
    );
  }

  testWidgets('the gate can keep the animation from playing', (tester) async {
    final c = ThemeController(initial: AppThemeId.notebook);
    await tester.pumpWidget(_app(c, gate: () => false));
    expect(find.byKey(const Key('ruled-veil')), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  test('only the home address counts as home', () {
    expect(isHomeAddress(''), isTrue);
    expect(isHomeAddress('/'), isTrue);
    expect(isHomeAddress('/?q=x'), isTrue);
    expect(isHomeAddress('/post/4'), isFalse);
    expect(isHomeAddress('/login'), isFalse);
  });

  test('the session flag is true once, then false', () {
    expect(
      firstTimeThisSession('t-${DateTime.now().microsecondsSinceEpoch}'),
      isTrue,
    );
    const k = 'same-key-twice';
    expect(firstTimeThisSession(k), isTrue);
    expect(firstTimeThisSession(k), isFalse);
  });

  testWidgets('a tap skips the opening animation', (tester) async {
    final c = ThemeController(initial: AppThemeId.notebook);
    await tester.pumpWidget(_app(c));
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(find.byKey(const Key('ruled-veil')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ruled-veil')), findsNothing);
  });
}
