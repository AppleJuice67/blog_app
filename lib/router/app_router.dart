import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../screens/create_post_screen.dart';
import '../screens/login_screen.dart';
import '../screens/not_found_screen.dart';
import '../screens/post_details_screen.dart';
import '../screens/home_screen.dart';
import '../screens/journal_screen.dart';
import '../theme/app_theme.dart';

final GoRouter appRouter = GoRouter(
  errorBuilder: (context, state) => const NotFoundScreen(),
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/journal',
      builder: (context, state) => const JournalScreen(),
    ),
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
      pageBuilder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        final extra = state.extra;
        final reduce = MediaQuery.disableAnimationsOf(context);
        return CustomTransitionPage<void>(
          key: state.pageKey,
          transitionDuration: reduce
              ? Duration.zero
              : Duration(milliseconds: context.t.isBugle ? 560 : 380),
          reverseTransitionDuration: reduce
              ? Duration.zero
              : const Duration(milliseconds: 260),
          child: id == null
              ? const NotFoundScreen()
              : PostDetailsScreen(
                  key: ValueKey('post-$id'),
                  postId: id,
                  initialPost: extra is Map<String, dynamic> ? extra : null,
                ),
          // A soft slide up with a fade, so opening a story feels like turning
          // a page rather than jumping.
          transitionsBuilder: (context, animation, _, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            if (context.t.isBugle) {
              // A newspaper page turning: it swings in from its left edge.
              return AnimatedBuilder(
                animation: curved,
                child: child,
                builder: (context, page) {
                  final v = curved.value;
                  return Opacity(
                    opacity: (v * 1.6).clamp(0.0, 1.0),
                    child: Transform(
                      alignment: Alignment.centerLeft,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0011)
                        ..rotateY((1 - v) * -1.15),
                      child: page,
                    ),
                  );
                },
              );
            }
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
      },
    ),
  ],
);
