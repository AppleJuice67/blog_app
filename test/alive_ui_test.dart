import 'package:blog_app/widgets/reading_overlay.dart';
import 'package:blog_app/widgets/typed_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {bool reduce = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('typed text types progressively and ends complete', (t) async {
    await t.pumpWidget(
      _host(
        const TypedText(
          segments: [TypedSegment('Hello world')],
          style: TextStyle(fontSize: 20),
        ),
      ),
    );
    expect(
      find.textContaining('Hello world', findRichText: true),
      findsOneWidget,
    );
    await t.pump(const Duration(milliseconds: 500 + 200));
    final mid = t
        .widgetList<RichText>(find.byType(RichText))
        .map((r) => r.text.toPlainText());
    expect(
      mid.any((s) => s.startsWith('Hell') && !s.startsWith('Hello world')),
      isTrue,
    );
    await t.pump(const Duration(seconds: 3));
    final end = t
        .widgetList<RichText>(find.byType(RichText))
        .map((r) => r.text.toPlainText());
    expect(end.where((s) => s == 'Hello world').length, 2);
  });

  testWidgets('reduced motion shows all text at once', (t) async {
    await t.pumpWidget(
      _host(
        const TypedText(
          segments: [TypedSegment('Hello world')],
          style: TextStyle(fontSize: 20),
        ),
        reduce: true,
      ),
    );
    final texts = t
        .widgetList<RichText>(find.byType(RichText))
        .map((r) => r.text.toPlainText());
    expect(texts.where((s) => s == 'Hello world').length, 2);
  });

  testWidgets('once-per-session text types the first time only', (t) async {
    TypedText.resetPlayed();
    Widget hero() => _host(
      const TypedText(
        segments: [TypedSegment('Hello world')],
        style: TextStyle(fontSize: 20),
        onceKey: 'k',
      ),
    );
    List<String> shown() => t
        .widgetList<RichText>(find.byType(RichText))
        .map((r) => r.text.toPlainText())
        .toList();

    await t.pumpWidget(hero());
    expect(shown().where((s) => s == 'Hello world').length, 1,
        reason: 'first visit starts empty (only the hidden full copy)');
    await t.pump(const Duration(seconds: 4));

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(hero());
    expect(shown().where((s) => s == 'Hello world').length, 2,
        reason: 'second visit shows it complete at once');
  });

  test('outline lists only sub-headings', () {
    final o = StoryOutline('Intro\n\n## One\nText\n\n> quote\n\n## Two\nMore');
    expect(o.titles, ['One', 'Two']);
    expect(o.keyAt(1), isNotNull);
    expect(o.keyAt(2), isNull);
  });
}
