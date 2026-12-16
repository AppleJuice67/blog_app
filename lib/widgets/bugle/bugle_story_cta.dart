import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'bugle_button.dart';
import 'bugle_eyebrow.dart';

/// Prompt shown only to the author, at the bottom of the front page.
class BugleStoryCta extends StatelessWidget {
  const BugleStoryCta({required this.onWriteStory, super.key});

  final VoidCallback onWriteStory;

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
          const BugleEyebrow('EDITOR\'S DESK'),
          const SizedBox(height: 8),
          Text('Ready for the next edition?', style: AppTextStyles.headline),
          const SizedBox(height: 8),
          Text(
            'Write a new update, story or project note.',
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 20),
          BugleButton(label: 'Write a story', onPressed: onWriteStory),
        ],
      ),
    );
  }
}
