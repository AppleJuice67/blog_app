import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../utils/read_time.dart';
import '../utils/server_time.dart';
import 'bugle/bugle_eyebrow.dart';
import 'full_image.dart';
import 'notebook/motion.dart';
import 'owner_actions.dart';
import 'read_badge.dart';
import '../theme/app_theme.dart';

class PostCard extends StatelessWidget {
  final int id;
  final String title;
  final String subtitle;
  final String content;
  final String? imageUrl;
  final String authorId;
  final String username;
  final String? createdAt;
  final VoidCallback onRefresh;
  final bool isLoggedIn;
  final int heroCount;
  final int menaceCount;
  final String? userVote;
  final bool featured;
  final String? eyebrow;
  final double? desktopHeight;
  final String? category;
  final bool allowReactions;

  const PostCard({
    super.key,
    required this.id,
    required this.authorId,
    required this.title,
    required this.subtitle,
    required this.content,
    required this.imageUrl,
    required this.username,
    required this.createdAt,
    required this.onRefresh,
    required this.isLoggedIn,
    this.heroCount = 0,
    this.menaceCount = 0,
    this.userVote,
    this.featured = false,
    this.eyebrow,
    this.desktopHeight,
    this.category,
    this.allowReactions = true,
  });

  @override
  Widget build(BuildContext context) => HardShadowPress(
    baseShadow: 3,
    builder: (context, shadow, shift) => Transform.translate(
      offset: Offset(shift, shift),
      child: _card(context, shadow),
    ),
  );

  Widget _card(BuildContext context, double shadow) {
    final date = createdAt != null
        ? DateFormat('MMM dd, yyyy').format(parseServerTime(createdAt!))
        : 'LATEST';
    final titleText = Text(
      title,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: context.t.headline.copyWith(
        fontSize: featured ? 32 : 26,
        height: 1.05,
      ),
    );
    final subtitleText = Text(
      subtitle,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: context.t.body,
    );
    final metadataText = Text(
      '$username · $date · ${readMinutes(content)} min read',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: context.t.caption,
    );

    return Container(
      height: desktopHeight,
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: context.t.surface,
        border: Border.all(color: context.t.ink, width: 2),
        boxShadow: [
          BoxShadow(color: context.t.ink, offset: Offset(shadow, shadow)),
        ],
      ),
      child: InkWell(
        onTap: () {
          context.push(
            '/post/$id',
            extra: <String, dynamic>{
              'id': id,
              'user_id': authorId.isEmpty ? null : authorId,
              'title': title,
              'subtitle': subtitle,
              'content': content,
              'category': category,
              'allow_reactions': allowReactions,
              'username': username,
              'created_at': createdAt,
              'image_url': imageUrl,
              'hero_count': heroCount,
              'menace_count': menaceCount,
              'user_vote': userVote,
            },
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (imageUrl != null && imageUrl!.isNotEmpty)
              Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  border: Border.all(color: context.t.ink, width: 2),
                ),
                child: AspectRatio(
                  aspectRatio: featured ? 2 : 16 / 9,
                  child: FullImage(
                    url: imageUrl!,
                    background: context.t.night
                        ? context.t.surface
                        : Colors.grey.shade200,
                    onError: () => Container(
                      color: context.t.night
                          ? context.t.surface
                          : Colors.grey.shade200,
                      child: Icon(Icons.broken_image, color: context.t.ink),
                    ),
                  ),
                ),
              ),
            if (desktopHeight == null)
              _buildContent(context, titleText, subtitleText, metadataText)
            else
              Expanded(
                child: _buildContent(
                  context,
                  titleText,
                  subtitleText,
                  metadataText,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    Widget titleText,
    Widget subtitleText,
    Widget metadataText,
  ) {
    final normalizedCategory = category?.trim();
    final displayEyebrow = featured
        ? normalizedCategory != null && normalizedCategory.isNotEmpty
              ? "${normalizedCategory.toUpperCase()} / THE EDITOR'S PICK"
              : "THE EDITOR'S PICK"
        : normalizedCategory != null && normalizedCategory.isNotEmpty
        ? normalizedCategory.toUpperCase()
        : null;
    final cardContent = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (displayEyebrow != null)
                Expanded(child: BugleEyebrow(displayEyebrow))
              else
                const Spacer(),
              ReadBadge(postId: id),
            ],
          ),
          if (displayEyebrow != null) const SizedBox(height: 8),
          titleText,
          const SizedBox(height: 8),
          subtitleText,
          const SizedBox(height: 10),
          metadataText,
          if (desktopHeight != null) const Spacer(),
          const SizedBox(height: 16),
          const SizedBox(height: 14),
          Text(
            'Read the story →',
            style: context.t.button.copyWith(color: context.t.link),
          ),
          OwnerActions(
            id: id,
            title: title,
            subtitle: subtitle,
            content: content,
            imageUrl: imageUrl,
            category: category,
            allowReactions: allowReactions,
            onRefresh: onRefresh,
          ),
        ],
      ),
    );
    return cardContent;
  }
}
