import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Renders a read-only preview of a story before publishing.
class BugleStoryPreview extends StatelessWidget {
  const BugleStoryPreview({
    required this.title,
    required this.subtitle,
    required this.content,
    this.imageBytes,
    this.imageUrl,
    super.key,
  });

  final String title;
  final String subtitle;
  final String content;
  final Uint8List? imageBytes;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final hasImage =
        imageBytes != null || (imageUrl != null && imageUrl!.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasImage)
          Container(
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.ink, width: 2),
              boxShadow: const [
                BoxShadow(color: AppColors.ink, offset: Offset(3, 3)),
              ],
            ),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: imageBytes != null
                  ? Image.memory(imageBytes!, fit: BoxFit.cover)
                  : Image.network(imageUrl!, fit: BoxFit.cover),
            ),
          ),
        Text(title, style: AppTextStyles.display),
        if (subtitle.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(subtitle, style: AppTextStyles.bodyLarge),
        ],
        const SizedBox(height: 24),
        Text(
          content,
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.ink,
            height: 1.7,
          ),
        ),
      ],
    );
  }
}
