import 'dart:convert';
import 'dart:typed_data';

import 'package:blog_app/providers/post_provider.dart';
import 'package:blog_app/screens/create_post_screen.dart';
import 'package:blog_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:provider/provider.dart';

// A 1x1 PNG; a trailing marker byte tells the three test photos apart.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

XFile _photo(int marker) =>
    XFile.fromData(Uint8List.fromList([..._png, marker]), name: 'p$marker.png');

class _FakePicker extends ImagePickerPlatform {
  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async => [_photo(1), _photo(2), _photo(3)];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  for (final id in [AppThemeId.notebook]) {
    testWidgets('tapping a thumbnail makes it the cover (${id.name})', (tester) async {
      final theme = AppTheme.of(id);
      ImagePickerPlatform.instance = _FakePicker();
      tester.view.physicalSize = const Size(1400, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => PostProvider(),
          child: MaterialApp(
            theme: ThemeData(extensions: [theme]),
            home: const CreatePostScreen(),
          ),
        ),
      );

      await tester.ensureVisible(find.textContaining('cover image', findRichText: true).first);
      await tester.tap(find.textContaining('Choose a cover image').first);
      await tester.pumpAndSettle();

      int bigPreviewMarker() {
        final first = tester.widgetList<Image>(find.byType(Image)).first;
        return (first.image as MemoryImage).bytes.last;
      }

      expect(find.text('COVER'), findsOneWidget);
      expect(bigPreviewMarker(), 1);

      // The third thumbnail is the last tile in the strip.
      final strip = find.byType(ListView).last;
      final tiles = find.descendant(of: strip, matching: find.byType(InkWell));
      expect(tiles, findsNWidgets(3));
      await tester.ensureVisible(tiles.at(2));
      await tester.tap(tiles.at(2));
      await tester.pumpAndSettle();

      expect(bigPreviewMarker(), 3, reason: 'photo 3 should now be the cover');
    });
  }
}
