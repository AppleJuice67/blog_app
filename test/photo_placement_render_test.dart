import 'dart:async';
import 'dart:convert';

import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/utils/story_blocks.dart';
import 'package:blog_app/widgets/story_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

final _png = Uri.dataFromBytes(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
  ),
  mimeType: 'image/png',
).toString();

const _story =
    'Opening paragraph of the story, long enough to read like one.\n\n'
    '[photo 3]\n\n'
    '## Middle\n\n'
    '[photo 2 side]\n'
    'A paragraph that sits beside the second photo in both themes.\n\n'
    '[photos]\n\n'
    'Closing line.';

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

  test('the Bugle keeps photo 1 as its lead unless it is placed', () {
    expect(placedPhotos(_story), {2, 1});
    expect(hasPhotoMarkers(_story), isTrue);
    final plan = planStory(_story, 5, skip: const {0});
    final spread = plan.where((p) => p.kind == PieceKind.mosaic).single;
    expect(spread.photos, [3, 4]);
  });

  Future<String> render(WidgetTester tester, AppTheme theme, double w) async {
    tester.view.physicalSize = Size(w, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [theme]),
        home: Scaffold(
          body: SingleChildScrollView(
            child: StoryPreview(
              title: 'Placed photos',
              subtitle: '',
              category: 'Life',
              content: _story,
              imageUrls: List.filled(5, _png),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    while (tester.takeException() != null) {}
    return [
      ...tester
          .widgetList<Text>(find.byType(Text))
          .map((w) => w.data ?? w.textSpan?.toPlainText() ?? ''),
      ...tester
          .widgetList<EditableText>(find.byType(EditableText))
          .map((w) => w.controller.text),
    ].join('|').toLowerCase();
  }

  testWidgets('Bugle text is ragged-right and ends with a square', (
    tester,
  ) async {
    final shown = await render(tester, bugle, 1100);
    expect(shown, contains('closing line.\u00a0\u25a0'));
    final aligns = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .map((w) => w.textAlign);
    expect(aligns, isNot(contains(TextAlign.justify)));
  });

  for (final width in [1100.0, 390.0]) {
    testWidgets('Bugle follows [photo N] lines at ${width.toInt()}px', (
      tester,
    ) async {
      final shown = await render(tester, bugle, width);
      expect(shown, isNot(contains('[photo')));
      expect(shown, contains('photo 1. tap to enlarge.'));
      expect(shown, contains('photo 3. tap to enlarge.'));
      expect(shown, contains('photo 2.'));
      expect(shown, contains('the photo spread'));
      expect(shown, contains('fig. 4'));
    });

    testWidgets('RL Notes follows [photo N] lines at ${width.toInt()}px', (
      tester,
    ) async {
      final shown = await render(tester, notebook, width);
      expect(shown, isNot(contains('[photo')));
      expect(shown, contains('photo 3 · tap to enlarge'));
      expect(shown, contains('photo 2'));
      expect(shown, contains('3 photos · tap any to view'));
    });
  }
}
