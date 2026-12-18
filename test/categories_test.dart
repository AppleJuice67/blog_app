import 'dart:async';

import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/utils/categories.dart';
import 'package:blog_app/widgets/category_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  late AppTheme notebook;
  late AppTheme bugle;
  setUpAll(() {
    runZonedGuarded(() {
      notebook = AppTheme.notebook;
      bugle = AppTheme.bugle;
    }, (e, s) {});
  });

  test('old single categories keep working', () {
    expect(splitCategories('Projects'), ['Projects']);
    expect(displayCategories('Projects'), 'Projects');
    expect(splitCategories(null), isEmpty);
    expect(splitCategories('  '), isEmpty);
    expect(displayCategories(''), isNull);
  });

  test('two categories are stored together and shown with a dot', () {
    expect(joinCategories(['Projects', 'Ideas']), 'Projects, Ideas');
    expect(splitCategories('Projects, Ideas'), ['Projects', 'Ideas']);
    expect(displayCategories('Projects, Ideas'), 'Projects · Ideas');
  });

  test('never more than two, no repeats, none gives null', () {
    expect(joinCategories(['A', 'B', 'C']), 'A, B');
    expect(joinCategories(const []), isNull);
    expect(splitCategories('Life, Life, Ideas'), ['Life', 'Ideas']);
  });

  for (final entry in {
    'RL Notes': () => notebook,
    'Bugle': () => bugle,
  }.entries) {
    testWidgets('${entry.key}: the picker allows two and no more', (
      tester,
    ) async {
      String? value;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, set) => MaterialApp(
            theme: ThemeData(extensions: [entry.value()]),
            home: Scaffold(
              body: CategoryPicker(
                selected: value,
                onChanged: (v) => set(() => value = v),
              ),
            ),
          ),
        ),
      );
      Finder chip(String name) => find.bySemanticsLabel('$name category');
      final handle = tester.ensureSemantics();
      await tester.tap(chip('Projects'));
      await tester.pump();
      await tester.tap(chip('Ideas'));
      await tester.pump();
      expect(value, 'Projects, Ideas');
      await tester.tap(chip('Life')); // a third one is refused
      await tester.pump();
      expect(value, 'Projects, Ideas');
      await tester.tap(chip('Projects')); // tapping a picked one removes it
      await tester.pump();
      expect(value, 'Ideas');
      handle.dispose();
    });
  }
}
