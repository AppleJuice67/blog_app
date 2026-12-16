import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';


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
            clipBehavior: context.t.isNotebook ? Clip.antiAlias : Clip.none,
            decoration: context.t.isNotebook
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: context.t.cardShadow,
                  )
                : BoxDecoration(
                    border: Border.all(color: context.t.ink, width: 2),
                    boxShadow: [
                      BoxShadow(color: context.t.ink, offset: Offset(3, 3)),
                    ],
                  ),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: imageBytes != null
                  ? Image.memory(imageBytes!, fit: BoxFit.cover)
                  : Image.network(imageUrl!, fit: BoxFit.cover),
            ),
          ),
        Text(title, style: context.t.display),
        if (subtitle.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(subtitle, style: context.t.bodyLarge),
        ],
        const SizedBox(height: 24),
        Text(
          content,
          style: context.t.bodyLarge.copyWith(
            color: context.t.ink,
            height: 1.7,
          ),
        ),
      ],
    );
  }
}
