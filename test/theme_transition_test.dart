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
    builder: (_, _) => Scaffold(body: Center(child: Text('theme:${c.id.name}'))),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('to Bugle: the picture spins in and the theme changes mid-way', (tester) async {
    final c = ThemeController();
    await tester.pumpWidget(_app(c));

    c.select(AppThemeId.bugle);
    await tester.pump();
    expect(find.byType(Image), findsOneWidget, reason: 'the front page shows');
    expect(c.id, AppThemeId.notebook, reason: 'not switched yet');

    await tester.pump(const Duration(milliseconds: 135)); // past the hold point
    expect(c.id, AppThemeId.bugle);

    await tester.pumpAndSettle();
    await tester.pump();
    expect(find.byType(Image), findsNothing, reason: 'overlay is gone at the end');
    expect(find.text('theme:bugle'), findsOneWidget);
  });

  testWidgets('to RL Notes: a veil with the RL mark, theme switches behind it', (tester) async {
    final c = ThemeController(initial: AppThemeId.bugle);
    await tester.pumpWidget(_app(c));

    c.select(AppThemeId.notebook);
    await tester.pump();
    expect(find.byKey(const Key('ruled-veil')), findsOneWidget, reason: 'veil shows');
    expect(c.id, AppThemeId.bugle, reason: 'not switched yet');

    await tester.pump(const Duration(milliseconds: 40)); // past the swap point
    expect(c.id, AppThemeId.notebook);

    await tester.pumpAndSettle();
    await tester.pump();
    expect(find.byKey(const Key('ruled-veil')), findsNothing, reason: 'veil is gone at the end');
    expect(find.text('theme:notebook'), findsOneWidget);
  });

  testWidgets('reduce motion: switches at once, no animation', (tester) async {
    final c = ThemeController();
    await tester.pumpWidget(_app(c, reduceMotion: true));
    c.select(AppThemeId.bugle);
    await tester.pump();
    expect(c.id, AppThemeId.bugle);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a second request during a transition is ignored', (tester) async {
    final c = ThemeController();
    await tester.pumpWidget(_app(c));
    c.select(AppThemeId.bugle);
    await tester.pump();
    c.select(AppThemeId.notebook); // same target as now: no-op, must not crash
    await tester.pumpAndSettle();
    expect(c.id, AppThemeId.bugle);
  });

  test('without a host, select switches immediately', () {
    final c = ThemeController();
    c.select(AppThemeId.bugle);
    expect(c.id, AppThemeId.bugle);
  });
}
