import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/widgets/bugle/bugle_button.dart';
import 'package:blog_app/widgets/bugle/bugle_publish_checklist.dart';
import 'package:blog_app/widgets/bugle/bugle_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

Widget _host(Widget child, AppTheme theme) => MaterialApp(
  theme: ThemeData(extensions: [theme]),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('Notebook checklist lists the five items', (tester) async {
    await tester.pumpWidget(_host(
      const BuglePublishChecklist(hasTitle: true, hasCoverImage: false, hasStory: true),
      AppTheme.notebook,
    ));
    for (final label in [
      'Title added',
      'Subtitle added',
      'Story has 150+ words',
      'Category chosen',
      'At least one photo',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('Bugle checklist keeps its three items', (tester) async {
    await tester.pumpWidget(_host(
      const BuglePublishChecklist(hasTitle: false, hasCoverImage: false, hasStory: false),
      AppTheme.bugle,
    ));
    expect(find.text('Add a clear title'), findsOneWidget);
    expect(find.text('Subtitle added'), findsNothing);
  });

  testWidgets('field labels: plain in login, small caps in the editor', (tester) async {
    final c = TextEditingController();
    await tester.pumpWidget(_host(
      Column(children: [
        BugleTextField(controller: c, label: 'Email'),
        BugleTextField(controller: c, label: 'TITLE'),
      ]),
      AppTheme.notebook,
    ));
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('TITLE'), findsOneWidget);
  });

  testWidgets('Notebook buttons are at least 44px tall', (tester) async {
    await tester.pumpWidget(_host(
      Column(children: [
        BugleButton(label: 'Go', onPressed: () {}),
        BugleButton(label: 'Back', variant: BugleButtonVariant.secondary, onPressed: () {}),
      ]),
      AppTheme.notebook,
    ));
    for (final label in ['Go', 'Back']) {
      final size = tester.getSize(find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)).first);
      expect(size.height, greaterThanOrEqualTo(44));
    }
  });
}
