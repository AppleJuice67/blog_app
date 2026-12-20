import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/read_stories.dart';

/// A small "Read" mark for a story this visitor has already opened.
/// Shows nothing for stories they have not read yet.
class ReadBadge extends StatelessWidget {
  const ReadBadge({required this.postId, super.key});

  final int postId;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<int>>(
      valueListenable: ReadStories.ids,
      builder: (context, ids, _) {
        if (!ids.contains(postId)) return const SizedBox.shrink();
        final t = context.t;
        final notebook = t.isNotebook;
        final color = notebook ? t.accent : t.ink;
        return Semantics(
          label: 'You have read this story',
          excludeSemantics: true,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: notebook ? 10 : 6,
              vertical: notebook ? 4 : 2,
            ),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(notebook ? 999 : 0),
              border: notebook ? null : Border.all(color: t.ink, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check, size: 14, color: color),
                const SizedBox(width: 4),
                Text(
                  notebook ? 'Read' : 'READ',
                  style: notebook
                      ? t.caption.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: color,
                          height: 1.2,
                        )
                      : t.eyebrow.copyWith(color: color, height: 1.2),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
