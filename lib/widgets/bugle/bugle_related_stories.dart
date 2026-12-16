import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../utils/server_time.dart';
import '../../theme/app_theme.dart';

/// Shows a few other stories readers can continue with.
class BugleRelatedStories extends StatelessWidget {
  const BugleRelatedStories({
    required this.posts,
    required this.onTap,
    super.key,
  });

  final List<Map<String, dynamic>> posts;
  final ValueChanged<Map<String, dynamic>> onTap;

  @override
  Widget build(BuildContext context) {
    final stories = posts.take(3).toList();
    if (stories.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Keep your curiosity going', style: context.t.headline),
        const SizedBox(height: 16),
        for (final post in stories)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: context.t.surface,
              border: Border.all(color: context.t.ink, width: 1.5),
              boxShadow: [
                BoxShadow(color: context.t.ink, offset: Offset(2, 2)),
              ],
            ),
            child: InkWell(
              onTap: () => onTap(post),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post['title'] ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.t.headline.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      post['subtitle'] ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.t.body,
                    ),
                    const SizedBox(height: 8),
                    Text(_metadata(post), style: context.t.caption),
                    const SizedBox(height: 8),
                    Text(
                      'Read the story →',
                      style: context.t.button.copyWith(
                        color: context.t.link,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _metadata(Map<String, dynamic> post) {
    final username = post['username'] ?? 'Unknown User';
    final createdAt = post['created_at'];
    if (createdAt == null) return username.toString();
    final date = DateFormat('MMM dd, yyyy').format(parseServerTime(createdAt));
    return '$username · $date';
  }
}
