import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'bugle_button.dart';
import 'bugle_eyebrow.dart';

class BugleStoryCta extends StatelessWidget {
  const BugleStoryCta({
    required this.isLoggedIn,
    required this.onWriteStory,
    required this.onJoin,
    required this.onLogin,
    super.key,
  });

  final bool isLoggedIn;
  final VoidCallback onWriteStory;
  final VoidCallback onJoin;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(color: AppColors.ink, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.ink, offset: Offset(4, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BugleEyebrow('YOUR TURN'),
          const SizedBox(height: 8),
          Text(
            'Have a story? Write it for the edition.',
            style: AppTextStyles.headline,
          ),
          const SizedBox(height: 8),
          Text(
            'Your perspective matters. Make it a good read.',
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (isLoggedIn)
                BugleButton(label: 'Write a story', onPressed: onWriteStory)
              else ...[
                BugleButton(label: 'Join the edition', onPressed: onJoin),
                BugleButton(
                  label: 'Log in',
                  variant: BugleButtonVariant.text,
                  onPressed: onLogin,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
