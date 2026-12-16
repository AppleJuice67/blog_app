import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart'; // Added google_fonts for newspaper typography
import 'theme/app_colors.dart';
import 'providers/auth_provider.dart';
import 'providers/post_provider.dart';
import 'providers/comment_provider.dart';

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

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
        ),

        ChangeNotifierProvider(
          create: (_) => PostProvider(),
        ),

        ChangeNotifierProvider(
          create: (_) => CommentProvider(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: appRouter,
      title: 'The Daily Bugle',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.mouse,
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.unknown
        },
      ),
      theme: ThemeData(
        useMaterial3: true,
        // SPIDER-MAN & DAILY BUGLE THEME
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.spideyRed, // Spidey Red
          primary: AppColors.spideyRed,
          secondary: AppColors.spideyBlue, // Spidey Blue
          surface: AppColors.newsprint,   // Newsprint
          onSurface: AppColors.ink,
        ),
        // NEWSPAPER TYPOGRAPHY
        textTheme: TextTheme(
          displayLarge: GoogleFonts.bebasNeue(
            fontSize: 48,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
            letterSpacing: 1.2,
          ),
          displayMedium: GoogleFonts.bebasNeue(
            fontSize: 36,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
          titleLarge: GoogleFonts.bebasNeue(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
            letterSpacing: 0.5,
          ),
          bodyLarge: GoogleFonts.playfairDisplay(
            fontSize: 18,
            height: 1.5,
            color: Colors.black87,
          ),
          bodyMedium: GoogleFonts.playfairDisplay(
            fontSize: 16,
            height: 1.4,
            color: Colors.black87,
          ),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.spideyRed, // Spidey Red
          foregroundColor: AppColors.paper,
          centerTitle: true,
          elevation: 4, // More elevation for a "heroic" pop
          shadowColor: Colors.black87,
          titleTextStyle: GoogleFonts.bebasNeue(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.paper,
            letterSpacing: 1.0,
          ),
          iconTheme: const IconThemeData(color: AppColors.paper),
          actionsIconTheme: const IconThemeData(color: AppColors.paper),
        ),
        cardTheme: CardThemeData(
          color: AppColors.paper,
          elevation: 4, // 3D comic effect
          shadowColor: AppColors.ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4), // Slightly rounded for hero feel
            side: const BorderSide(color: AppColors.ink, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.spideyRed,
            foregroundColor: AppColors.paper,
            elevation: 6, // COMIC POP: Strong shadow
            shadowColor: AppColors.ink,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8), // Heroic curve
              side: const BorderSide(color: AppColors.ink, width: 2), // Bold ink outline
            ),
            textStyle: GoogleFonts.bebasNeue(fontSize: 18, letterSpacing: 1.5),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.paper,
            textStyle: GoogleFonts.bebasNeue(fontSize: 18, letterSpacing: 1),
          ),
        ),
      ),
    );
  }
}