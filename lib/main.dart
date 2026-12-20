import 'package:flutter/material.dart';
import 'utils/reading_size.dart';
import 'utils/read_stories.dart';
import 'dart:ui';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'theme/theme_controller.dart';
import 'theme/theme_transition.dart';
import 'providers/auth_provider.dart';
import 'providers/post_provider.dart';

import 'package:go_router/go_router.dart';
import 'router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Make pushed pages (e.g. /post/42) show up in the browser URL, so
  // refresh and shared links open the same story.
  GoRouter.optionURLReflectsImperativeAPIs = true;

  await Supabase.initialize(
    url: 'https://rffcocrodabklbbwazwn.supabase.co',
    publishableKey: 'sb_publishable_jgW8dYxT0HLdHW7NzF3WJA_v8jjxjK7',
  );

  final themeController = await ThemeController.load();
  await ReadingSize.load();
  await ReadStories.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeController),
        ChangeNotifierProvider(create: (_) => AuthProvider()),

        ChangeNotifierProvider(create: (_) => PostProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>().theme;
    return MaterialApp.router(
      routerConfig: appRouter,
      builder: (context, child) => ThemeTransitionHost(
        controller: context.read<ThemeController>(),
        intro: true,
        child: child ?? const SizedBox.shrink(),
      ),
      // Skip the theme cross-fade when the system asks for less motion.
      // Theme changes are covered by their own transitions, so the Material
      // cross-fade would only show through them.
      themeAnimationDuration: Duration.zero,
      title: theme.isNotebook ? 'RL Notes' : 'The Daily Bugle',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.mouse,
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.unknown,
        },
      ),
      theme: theme.materialTheme,
    );
  }
}
