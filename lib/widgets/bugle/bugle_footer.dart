import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import 'bugle_logo.dart';

/// Displays the simple Daily Bugle site footer, including the quiet
/// "Author login" link that replaces public sign-up.
class BugleFooter extends StatelessWidget {
  const BugleFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthProvider>().isLoggedIn;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 20,
        runSpacing: 12,
        children: [
          const BugleLogo(size: 26),
          const Text('Personal updates, told like the morning paper.'),
          if (!isLoggedIn)
            InkWell(
              onTap: () => context.push('/login'),
              child: const Text(
                'Author login',
                style: TextStyle(
                  color: AppColors.mutedText,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          const Text('© 2026 Daily Bugle'),
        ],
      ),
    );
  }
}
