import 'dart:async';

import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/widgets/bugle/bugle_related_stories.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  test('the opening skips headings, quotes and photo lines', () {
    expect(
      storyOpening(
        '## Start\n\n> A quote\n\n[photo 1]\n\nFirst real words.\n\nMore.',
      ),
      'First real words.',
    );
    expect(storyOpening(null), '');
    expect(storyOpening('## Only a heading'), '');
  });

  testWidgets('teasers show section, read time and the opening lines', (
    tester,
  ) async {
    late AppTheme bugle;
    runZonedGuarded(() => bugle = AppTheme.bugle, (e, s) {});
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tapped = <Object?>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [bugle]),
        home: Scaffold(
          body: SingleChildScrollView(
            child: BugleRelatedStories(
              posts: [
                {
                  'id': 4,
                  'title': 'The end of one chapter',
                  'category': 'Life',
                  'content': '## Intro\n\nFour years of challenges and growth.',
                },
              ],
              onTap: (p) => tapped.add(p['id']),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    while (tester.takeException() != null) {}
    expect(find.text('LIFE · 1 MIN READ'), findsOneWidget);
    expect(find.text('Four years of challenges and growth.'), findsWidgets);
    await tester.tap(find.text('The end of one chapter'));
    expect(tapped, [4]);
  });
}
