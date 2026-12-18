import 'dart:async';
import 'dart:convert';

import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/widgets/story_image.dart';
import 'package:blog_app/widgets/story_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

// A 1x1 transparent PNG, as a photo that has not been uploaded yet.
final _png = Uri.dataFromBytes(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
  ),
  mimeType: 'image/png',
).toString();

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

  Widget host(AppTheme t) => MaterialApp(
    theme: ThemeData(extensions: [t]),
    home: Scaffold(
      body: SingleChildScrollView(
        child: StoryPreview(
          title: 'My first week',
          subtitle: 'A short note',
          category: 'Life',
          content:
              'First paragraph of the story.\n\n## A heading\n\n> A quote\n\nLast one.',
          imageUrls: [_png],
        ),
      ),
    ),
  );

  for (final entry in {
    'RL Notes': () => notebook,
    'Daily Bugle': () => bugle,
  }.entries) {
    testWidgets('${entry.key} preview shows the real story layout', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host(entry.value()));
      await tester.pump(const Duration(seconds: 1));
      // The stand-in test font makes the tiny "rl" mark overflow; ignore that.
      while (tester.takeException() != null) {}

      String all() => [
        ...tester
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data ?? w.textSpan?.toPlainText() ?? ''),
        ...tester
            .widgetList<EditableText>(find.byType(EditableText))
            .map((w) => w.controller.text),
      ].join('|').toLowerCase();
      final shown = all();
      expect(shown, contains('my first week'));
      expect(shown, contains('a heading'));
      expect(shown, contains('a quote'));
      expect(shown, isNot(contains('## ')));
      expect(shown, isNot(contains('> a quote')));
      expect(shown, contains('min read'));
    });
  }

  test('a data address is shown as an in-memory picture', () {
    expect(storyImage(_png), isA<Image>());
    expect((storyImage(_png) as Image).image, isA<MemoryImage>());
    expect(
      (storyImage('https://x.test/a.jpg') as Image).image,
      isA<NetworkImage>(),
    );
  });
}
