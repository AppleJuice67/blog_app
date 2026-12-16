import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_eyebrow.dart';
import '../widgets/bugle/bugle_logo.dart';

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
      backgroundColor: AppColors.newsprint,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  border: Border.all(color: AppColors.ink, width: 2),
                  boxShadow: const [
                    BoxShadow(color: AppColors.ink, offset: Offset(4, 4)),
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
                    Text(headline, style: AppTextStyles.display),
                    const SizedBox(height: 8),
                    Text(message, style: AppTextStyles.body),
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
