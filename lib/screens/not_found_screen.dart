import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_eyebrow.dart';
import '../widgets/bugle/bugle_logo.dart';
import '../theme/app_theme.dart';

/// Shown for unknown routes and stories that no longer exist.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({
    super.key,
    this.headline = 'Story pulled from the presses.',
    this.message = "We couldn't find the page you were looking for.",
  });

  final String headline;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.t.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: context.t.surface,
                  border: Border.all(color: context.t.ink, width: 2),
                  boxShadow: [
                    BoxShadow(color: context.t.ink, offset: Offset(4, 4)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BugleLogo(size: 32),
                    const SizedBox(height: 20),
                    const BugleEyebrow('ERROR 404 · EXTRA! EXTRA!'),
                    const SizedBox(height: 12),
                    Text(headline, style: context.t.display),
                    const SizedBox(height: 8),
                    Text(message, style: context.t.body),
                    const SizedBox(height: 20),
                    BugleButton(
                      label: 'Back to the front page',
                      onPressed: () => context.go('/'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
