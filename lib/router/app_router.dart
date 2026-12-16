import 'package:flutter/widgets.dart' show ValueKey;
import 'package:go_router/go_router.dart';
import '../screens/create_post_screen.dart';
import '../screens/login_screen.dart';
import '../screens/not_found_screen.dart';
import '../screens/post_details_screen.dart';
import '../screens/register_screen.dart';
import '../screens/home_screen.dart';

final GoRouter appRouter = GoRouter(
  errorBuilder: (context, state) => const NotFoundScreen(),
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/create-post',
      builder: (context, state) => const CreatePostScreen(),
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
