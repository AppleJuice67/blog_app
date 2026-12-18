import 'dart:async';

import 'package:blog_app/theme/app_theme.dart';
import 'package:blog_app/utils/story_reactions.dart';
import 'package:blog_app/widgets/reaction_bar.dart';
import 'package:blog_app/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  Widget host(AppTheme t, Widget child) => MaterialApp(
    theme: ThemeData(extensions: [t]),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  testWidgets('skeletons draw in both looks and announce loading', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    for (final t in [notebook, bugle]) {
      await tester.pumpWidget(host(t, const FeedSkeleton()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(SkeletonBlock), findsWidgets);
      expect(find.bySemanticsLabel('Loading stories'), findsOneWidget);
      await tester.pumpWidget(host(t, const ArticleSkeleton()));
      expect(find.bySemanticsLabel('Loading story'), findsOneWidget);
    }
    handle.dispose();
  });

  testWidgets('no heart is shown when reactions are off or not set up', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      host(notebook, const ReactionBar(postId: 1, allowed: false)),
    );
    expect(find.byIcon(Icons.favorite_border), findsNothing);
    // Not set up (no database in tests): the heart stays hidden, no crash.
    await tester.pumpWidget(host(bugle, const ReactionBar(postId: 1)));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    expect(find.byIcon(Icons.favorite_border), findsNothing);
  });

  test('flipping a heart moves the count by one and never below zero', () {
    expect(const ReactionInfo(3, false).flipped().count, 4);
    expect(const ReactionInfo(3, false).flipped().mine, isTrue);
    expect(const ReactionInfo(3, true).flipped().count, 2);
    expect(const ReactionInfo(0, true).flipped().count, 0);
  });

  test('a device keeps the same private id between visits', () async {
    SharedPreferences.setMockInitialValues({});
    final a = await StoryReactions.deviceId();
    expect(a.length, 24);
    expect(await StoryReactions.deviceId(), a);
  });
}
