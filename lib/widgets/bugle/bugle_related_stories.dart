import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../theme/app_theme.dart';
import '../../utils/categories.dart';
import '../../utils/read_time.dart';
import '../../utils/server_time.dart';
import '../../utils/story_blocks.dart';
import '../full_image.dart';
import '../read_badge.dart';

/// The story's opening lines, without headings, quotes or photo lines, for a
/// preview card. Empty when the story has no paragraph.
String storyOpening(String? content) {
  for (final b in parseStoryBlocks(content ?? '')) {
    if (b.type == StoryBlockType.paragraph && b.text.trim().isNotEmpty) {
      return b.text.trim();
    }
  }
  return '';
}

/// Other stories to read next, as newspaper teasers: the cover photo, the
/// section and reading time, the headline and the story's first lines, so a
/// reader can tell what each one is about before opening it.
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
    final t = context.t;
    final stories = posts.take(3).toList();
    if (stories.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Keep your curiosity going', style: t.headline),
        ),
        const SizedBox(height: 6),
        Container(height: 3, color: t.ink),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final fit = constraints.maxWidth >= 760
                ? 3
                : (constraints.maxWidth >= 520 ? 2 : 1);
            // Two stories share the row rather than leave a gap.
            final columns = fit < stories.length ? fit : stories.length;
            const gap = 20.0;
            if (columns == stories.length && columns > 1) {
              // One row: cards stretch to the same height.
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < stories.length; i++) ...[
                      if (i > 0) const SizedBox(width: gap),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 3, bottom: 3),
                          child: _Teaser(
                            post: stories[i],
                            onTap: () => onTap(stories[i]),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns - 3;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final post in stories)
                  SizedBox(
                    width: width,
                    child: _Teaser(post: post, onTap: () => onTap(post)),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Teaser extends StatefulWidget {
  const _Teaser({required this.post, required this.onTap});

  final Map<String, dynamic> post;
  final VoidCallback onTap;

  @override
  State<_Teaser> createState() => _TeaserState();
}

class _TeaserState extends State<_Teaser> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final post = widget.post;
    final id = post['id'];
    final title = (post['title'] as String?) ?? '';
    final cover = post['image_url'] as String?;
    final content = post['content'] as String?;
    final opening = storyOpening(content);
    final category = displayCategories(post['category'] as String?);
    final created = post['created_at'] as String?;
    final section = [
      if (category != null && category.isNotEmpty) category.toUpperCase(),
      '${readMinutes(content ?? '')} MIN READ',
    ].join(' · ');
    final date = created == null
        ? null
        : DateFormat('MMM d, yyyy').format(parseServerTime(created));

    return Semantics(
      button: true,
      label: 'Read story: $title',
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            transform: Matrix4.translationValues(
              _hover ? -2 : 0,
              _hover ? -2 : 0,
              0,
            ),
            decoration: BoxDecoration(
              color: t.surface,
              border: Border.all(color: t.ink, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: t.ink,
                  offset: _hover ? const Offset(5, 5) : const Offset(3, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: t.ink, width: 1.5),
                      ),
                    ),
                    child: cover != null && cover.isNotEmpty
                        ? FullImage(
                            url: cover,
                            background: t.night
                                ? t.background
                                : Colors.grey.shade200,
                            onError: () => _NoPhoto(text: opening),
                          )
                        : _NoPhoto(text: opening),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              section,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.eyebrow.copyWith(color: t.accent),
                            ),
                          ),
                          if (id is int) ReadBadge(postId: id),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: t.headline.copyWith(
                          fontSize: 22,
                          height: 1.05,
                          color: _hover ? t.accent : t.ink,
                        ),
                      ),
                      if (opening.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          opening,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: t.body.copyWith(fontSize: 14.5, height: 1.5),
                        ),
                      ],
                      const SizedBox(height: 10),
                      if (date != null) Text(date, style: t.caption),
                      const SizedBox(height: 6),
                      Text(
                        'Read the story →',
                        style: t.button.copyWith(color: t.link),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Stands in for a missing cover: the story's first words, set large.
class _NoPhoto extends StatelessWidget {
  const _NoPhoto({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return ColoredBox(
      color: t.accentSoft,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Text(
            text.isEmpty ? 'THE DAILY BUGLE' : '“$text”',
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: t.display.copyWith(
              fontSize: 20,
              height: 1.1,
              color: t.accent,
            ),
          ),
        ),
      ),
    );
  }
}
