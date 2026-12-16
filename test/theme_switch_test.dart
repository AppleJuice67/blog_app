import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/theme/theme_controller.dart';
import 'package:blog_app/widgets/theme_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('persistence', () {
    test('defaults to Notebook when nothing is saved', () async {
      SharedPreferences.setMockInitialValues({});
      final c = await ThemeController.load();
      expect(c.id, AppThemeId.notebook);
    });

    test('restores a saved Bugle choice', () async {
      SharedPreferences.setMockInitialValues({ThemeController.storageKey: 'bugle'});
      final c = await ThemeController.load();
      expect(c.id, AppThemeId.bugle);
    });

    test('an unknown saved value falls back to Notebook', () async {
      SharedPreferences.setMockInitialValues({ThemeController.storageKey: 'tva'});
      final c = await ThemeController.load();
      expect(c.id, AppThemeId.notebook);
    });

    test('selecting saves, and the next launch sees it', () async {
      SharedPreferences.setMockInitialValues({});
      final first = await ThemeController.load();
      first.select(AppThemeId.bugle);
      await Future<void>.delayed(Duration.zero);
      final second = await ThemeController.load();
      expect(second.id, AppThemeId.bugle);
      second.select(AppThemeId.notebook);
      await Future<void>.delayed(Duration.zero);
      expect((await ThemeController.load()).id, AppThemeId.notebook);
    });
  });

  group('theme picker', () {
    Future<ThemeController> pump(WidgetTester tester, AppThemeId start) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = ThemeController(initial: start);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: controller,
          child: Consumer<ThemeController>(
            builder: (context, c, _) => MaterialApp(
              theme: ThemeData(extensions: [c.theme]),
              home: const Scaffold(body: Center(child: ThemeSelector())),
            ),
          ),
        ),
      );
      return controller;
    }

    testWidgets('button opens a picker with both preview cards', (tester) async {
      await pump(tester, AppThemeId.notebook);
      expect(find.text('Choose a look'), findsNothing);
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a look'), findsOneWidget);
      expect(find.text('RL Notes'), findsWidgets);
      expect(find.text('Daily Bugle'), findsNothing); // only the card name
      expect(find.text('Bugle'), findsOneWidget);
    });

    testWidgets('choosing a card switches and closes the picker', (tester) async {
      final c = await pump(tester, AppThemeId.notebook);
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bugle'));
      await tester.pumpAndSettle();
      expect(c.id, AppThemeId.bugle);
      expect(find.text('Choose a look'), findsNothing);
      expect(find.text('THEME'), findsOneWidget); // Bugle styling
    });

    testWidgets('spoken labels and 44px target', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, AppThemeId.notebook);
      expect(tester.getSize(find.bySemanticsLabel('Change theme')).height, greaterThanOrEqualTo(44));
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('RL Notes theme, current'), findsOneWidget);
      expect(find.bySemanticsLabel('Bugle theme'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('keyboard: Tab to the button and Enter opens it', (tester) async {
      await pump(tester, AppThemeId.notebook);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Choose a look'), findsOneWidget);
    });
  });
}
