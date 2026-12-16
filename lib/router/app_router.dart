import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../screens/archive_screen.dart';
import '../screens/create_post_screen.dart';
import '../screens/login_screen.dart';
import '../screens/not_found_screen.dart';
import '../screens/post_details_screen.dart';
import '../screens/home_screen.dart';
import '../theme/app_theme.dart';

final GoRouter appRouter = GoRouter(
  errorBuilder: (context, state) => const NotFoundScreen(),
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(path: '/archive', builder: (context, state) => const ArchiveScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/create-post',
      builder: (context, state) {
        // The database enforces this too; this only keeps visitors from
        // seeing an editor they could never save from.
        final auth = context.watch<AuthProvider>();
        if (!auth.isReady) {
          return Scaffold(
            backgroundColor: context.t.background,
            body: Center(
              child: CircularProgressIndicator(color: context.t.accent),
            ),
          );
        }
        if (!auth.isOwner) {
          return const NotFoundScreen(
            kind: NotFoundKind.privateDesk,
            headline: 'This desk is private.',
            message: 'Only the author can write stories.',
          );
        }
        return const CreatePostScreen();
      },
    ),
    // Deep-linkable: /post/42 works on refresh and when shared. Passing the
    // story as `extra` only makes the first paint instant.
    GoRoute(
      path: '/post/:id',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) return const NotFoundScreen();
        final extra = state.extra;
        return PostDetailsScreen(
          key: ValueKey('post-$id'),
          postId: id,
          initialPost: extra is Map<String, dynamic> ? extra : null,
        );
      },
    ),
  ],
);
