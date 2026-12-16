import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../theme/app_theme.dart';
import '../../utils/read_time.dart';
import '../../utils/server_time.dart';
import '../gallery/post_gallery.dart';
import 'notebook_home_parts.dart';
import 'notebook_nav_bar.dart';
import 'notebook_story_card.dart';

/// The Notebook story page: back link, title block, byline, photos, article
/// column, related stories and footer, under the shared top bar.
class NotebookStoryView extends StatelessWidget {
  const NotebookStoryView({
    required this.post,
    required this.imageUrls,
    required this.related,
    required this.isLoggedIn,
    required this.isOwner,
    required this.onBack,
    required this.onShare,
    required this.onEdit,
    required this.onDelete,
    required this.onWriteStory,
    required this.onLogout,
    super.key,
  });

  final Map<String, dynamic> post;
  final List<String> imageUrls;
  final List<Map<String, dynamic>> related;
  final bool isLoggedIn;
  final bool isOwner;
  final VoidCallback onBack;
  final VoidCallback onShare;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onWriteStory;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 700;
    final margin = notebookMargin(context);

    final createdAt = post['created_at'] as String?;
    final date = createdAt == null
        ? null
        : DateFormat('MMM d, yyyy').format(parseServerTime(createdAt));
    final content = (post['content'] as String?) ?? '';
    final username = (post['username'] as String?)?.trim();
    final author = username == null || username.isEmpty ? 'The author' : username;
    final category = (post['category'] as String?)?.trim();
    final subtitle = (post['subtitle'] as String?) ?? '';

    return Column(
      children: [
        NotebookNavBar(
          isLoggedIn: isLoggedIn,
          isOwner: isOwner,
          onStories: () => context.go('/'),
          onWriteStory: onWriteStory,
          onLogout: onLogout,
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120 + 128),
            child: Padding(
              padding: EdgeInsets.fromLTRB(margin, wide ? 40 : 16, margin, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: onBack,
                      borderRadius: BorderRadius.circular(8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.chevron_left, size: 22, color: t.muted),
                            const SizedBox(width: 6),
                            Text(
                              'All stories',
                              style: t.caption.copyWith(fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (category != null && category.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(category.toUpperCase(), style: t.eyebrow),
                  ],
                  const SizedBox(height: 12),
                  Semantics(
                    header: true,
                    child: SelectableText(
                      (post['title'] as String?) ?? '',
                      style: t.display.copyWith(
                        fontSize: wide ? 64 : 36,
                        height: 1.06,
                        letterSpacing: -0.025 * (wide ? 64 : 36),
                      ),
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Text(
                        subtitle,
                        style: t.body.copyWith(
                          fontSize: wide ? 22 : 18,
                          height: 1.5,
                          color: t.muted,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                  _Byline(
                    author: author,
                    meta: [?date, '${readMinutes(content)} min read'].join(' · '),
                    isOwner: isOwner,
                    onShare: onShare,
                    onEdit: onEdit,
                    onDelete: onDelete,
                  ),
                  if (imageUrls.isNotEmpty) ...[
                    SizedBox(height: wide ? 16 : 8),
                    PostGallery(urls: imageUrls),
                  ],
                ],
              ),
            ),
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720 + 48),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, wide ? 40 : 24, 24, 24),
              child: _Article(content: content),
            ),
          ),
        ),
        if (related.isNotEmpty)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Padding(
                padding: EdgeInsets.fromLTRB(margin, wide ? 40 : 24, margin, 8),
                child: _Related(posts: related),
              ),
            ),
          ),
        const SizedBox(height: 64),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kNotebookMaxWidth),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: margin),
              child: NotebookFooter(isLoggedIn: isLoggedIn),
            ),
          ),
        ),
      ],
    );
  }
}

class _Byline extends StatelessWidget {
  const _Byline({
    required this.author,
    required this.meta,
    required this.isOwner,
    required this.onShare,
    required this.onEdit,
    required this.onDelete,
  });

  final String author;
  final String meta;
  final bool isOwner;
  final VoidCallback onShare;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final initial = author.characters.first.toUpperCase();

    final who = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: t.accentSoft, shape: BoxShape.circle),
          child: Text(
            initial,
            style: t.headline.copyWith(fontSize: 18, height: 1, color: t.accent),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                author,
                style: t.body.copyWith(fontSize: 15, fontWeight: FontWeight.w500),
              ),
              Text(meta, style: t.caption),
            ],
          ),
        ),
      ],
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isOwner) ...[
          IconButton(
            tooltip: 'Edit story',
            icon: Icon(Icons.edit_outlined, color: t.ink),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Delete story',
            icon: Icon(Icons.delete_outline, color: t.error),
            onPressed: onDelete,
          ),
          const SizedBox(width: 4),
        ],
        OutlinedButton.icon(
          onPressed: onShare,
          icon: const Icon(Icons.ios_share, size: 18),
          label: const Text('Share'),
          style: OutlinedButton.styleFrom(
            foregroundColor: t.ink,
            backgroundColor: t.surface,
            minimumSize: const Size(44, 48),
            padding: const EdgeInsets.symmetric(horizontal: 22),
            side: BorderSide(color: t.hairline),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(t.radiusButton),
            ),
            textStyle: t.button,
          ),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        border: Border.symmetric(horizontal: BorderSide(color: t.hairline)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 12,
        spacing: 12,
        children: [who, actions],
      ),
    );
  }
}

/// The article text, one selectable block per paragraph.
class _Article extends StatelessWidget {
  const _Article({required this.content});

  final String content;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final paragraphs = content
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in paragraphs)
          Padding(
            padding: EdgeInsets.only(bottom: wide ? 26 : 22),
            child: SelectableText(
              p,
              style: t.bodyLarge.copyWith(
                fontSize: wide ? 20 : 18,
                height: 1.75,
                color: const Color(0xFF23262D),
              ),
            ),
          ),
      ],
    );
  }
}

class _Related extends StatelessWidget {
  const _Related({required this.posts});

  final List<Map<String, dynamic>> posts;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 700;
    final columns = width >= 1000 ? 3 : (wide ? 2 : 1);
    final gap = wide ? 28.0 : 16.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Related stories',
            style: t.headline.copyWith(fontSize: wide ? 30 : 24),
          ),
        ),
        SizedBox(height: wide ? 24 : 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final post in posts)
                  SizedBox(
                    width: cardWidth,
                    child: NotebookStoryCard(post: post, onRefresh: () {}),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
