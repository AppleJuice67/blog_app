import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Shows the live completion status of the story publishing essentials.
class BuglePublishChecklist extends StatelessWidget {
  const BuglePublishChecklist({
    required this.hasTitle,
    required this.hasCoverImage,
    required this.hasStory,
    super.key,
  });

  final bool hasTitle;
  final bool hasCoverImage;
  final bool hasStory;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Before you publish', style: AppTextStyles.headline),
        const SizedBox(height: 12),
        _ChecklistRow(label: 'Add a clear title', isDone: hasTitle),
        _ChecklistRow(label: 'Choose a cover image', isDone: hasCoverImage),
        _ChecklistRow(label: 'Write your story', isDone: hasStory),
      ],
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({required this.label, required this.isDone});

  final String label;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            isDone ? Icons.check_circle : Icons.radio_button_unchecked,
            color: isDone ? AppColors.spideyBlue : AppColors.mutedText,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}
