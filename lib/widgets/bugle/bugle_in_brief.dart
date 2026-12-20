import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../theme/app_theme.dart';
import '../../utils/categories.dart';
import '../../utils/read_time.dart';
import '../../utils/server_time.dart';
import '../read_badge.dart';

/// The headline column beside the lead story on the Bugle front page:
/// a short run of stories, newspaper style, with a link to the archive.
class BugleInBrief extends StatelessWidget {
  const BugleInBrief({required this.posts, super.key});

  final List<Map<String, dynamic>> posts;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'IN BRIEF',
            style: t.headline.copyWith(fontSize: 28, color: t.accent),
          ),
        ),
        const SizedBox(height: 6),
        Container(height: 3, color: t.ink),
        for (final post in posts) _BriefItem(post: post),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => context.push('/journal'),
            style: TextButton.styleFrom(
              foregroundColor: t.link,
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 44),
            ),
            child: Text(
              'See the full archive →',
              style: t.button.copyWith(color: t.link),
            ),
          ),
        ),
      ],
    );
  }
}

class _BriefItem extends StatefulWidget {
  const _BriefItem({required this.post});

  final Map<String, dynamic> post;

  @override
  State<_BriefItem> createState() => _BriefItemState();
}

class _BriefItemState extends State<_BriefItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final post = widget.post;
    final id = post['id'] as int;
    final title = (post['title'] as String?) ?? '';
    final category = displayCategories(post['category'] as String?);
    final created = post['created_at'] as String?;
    final date = created == null
        ? null
        : DateFormat('MMM d').format(parseServerTime(created));
    final minutes = readMinutes((post['content'] as String?) ?? '');
    final meta = [?date, '$minutes min read'].join(' · ');

    return Semantics(
      button: true,
      label: 'Read story: $title',
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: () => context.push('/post/$id', extra: post),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: t.ink.withValues(alpha: .35)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (category != null)
                      Expanded(
                        child: Text(
                          category.toUpperCase(),
                          style: t.eyebrow.copyWith(color: t.accent),
                        ),
                      )
                    else
                      const Spacer(),
                    ReadBadge(postId: id),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: t.headline.copyWith(
                    fontSize: 24,
                    height: 1.05,
                    color: _hover ? t.accent : t.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(meta, style: t.caption),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
