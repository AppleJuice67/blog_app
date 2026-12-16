import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/widgets/gallery/photo_viewer.dart';
import 'package:blog_app/widgets/gallery/post_gallery.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

List<String> _urls(int n) => [for (var i = 0; i < n; i++) 'http://localhost/p$i.jpg'];

Widget _host(Widget child, {AppTheme? theme, Size size = const Size(1000, 1400)}) =>
    MediaQuery(
      data: MediaQueryData(size: size),
      child: MaterialApp(
        theme: ThemeData(extensions: [theme ?? AppTheme.notebook]),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Finder tiles() => find.bySemanticsLabel(RegExp(r'^Open photo'));

  group('PostGallery layout', () {
    for (final n in [1, 2, 3, 4, 5]) {
      testWidgets('$n photo(s) show ${n > 3 ? 3 : n} tile(s)', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_host(PostGallery(urls: _urls(n))));
        expect(tiles(), findsNWidgets(n > 3 ? 3 : n));
        handle.dispose();
      });
    }

    testWidgets('4+ photos show a +N tile on the last one', (tester) async {
      await tester.pumpWidget(_host(PostGallery(urls: _urls(5))));
      expect(find.text('+2'), findsOneWidget);
    });

    testWidgets('1-3 photos never show a +N tile', (tester) async {
      await tester.pumpWidget(_host(PostGallery(urls: _urls(3))));
      expect(find.textContaining('+'), findsNothing);
    });

    testWidgets('labels follow the theme', (tester) async {
      await tester.pumpWidget(_host(PostGallery(urls: _urls(2))));
      expect(find.text('Photo 1 of 2'), findsOneWidget);
      await tester.pumpWidget(
        _host(PostGallery(urls: _urls(2)), theme: AppTheme.bugle),
      );
      await tester.pumpAndSettle(); // the theme change animates
      expect(find.text('PHOTO 1 OF 2'), findsOneWidget);
    });

    testWidgets('no photos renders nothing', (tester) async {
      await tester.pumpWidget(_host(const PostGallery(urls: [])));
      expect(find.byType(Image), findsNothing);
    });
  });

  group('PhotoViewer', () {
    Future<void> open(WidgetTester tester, {int count = 5, int start = 1}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [AppTheme.notebook]),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showPhotoViewer(
                context,
                urls: _urls(count),
                initialIndex: start,
                captions: List.filled(count, 'A caption'),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the counter and caption', (tester) async {
      await open(tester);
      expect(find.text('2 / 5'), findsOneWidget);
      expect(find.text('A caption'), findsOneWidget);
    });

    testWidgets('arrow keys move between photos and stop at the ends', (tester) async {
      await open(tester, start: 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('1 / 5'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('2 / 5'), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
      expect(find.text('5 / 5'), findsOneWidget);
    });

    testWidgets('next and previous buttons work', (tester) async {
      await open(tester);
      await tester.tap(find.bySemanticsLabel('Next photo'));
      await tester.pumpAndSettle();
      expect(find.text('3 / 5'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Previous photo'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 5'), findsOneWidget);
    });

    testWidgets('Esc and the close button close it', (tester) async {
      await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('2 / 5'), findsNothing);

      await open(tester);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 5'), findsNothing);
    });

    testWidgets('a single photo has no counter arrows', (tester) async {
      await open(tester, count: 1, start: 0);
      expect(find.text('1 / 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Next photo'), findsNothing);
    });
  });
}
