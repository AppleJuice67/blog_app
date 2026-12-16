import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/post_provider.dart';
import '../screens/create_post_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/read_time.dart';
import '../utils/server_time.dart';
import 'bugle/bugle_eyebrow.dart';
import 'pixel_spidey_icon.dart';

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
  Widget build(BuildContext context) {
    final date = createdAt != null
        ? DateFormat('MMM dd, yyyy').format(parseServerTime(createdAt!))
        : 'LATEST';
    final titleText = Text(
      title,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.headline.copyWith(
        fontSize: featured ? 32 : 26,
        height: 1.05,
      ),
    );
    final subtitleText = Text(
      subtitle,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.body,
    );
    final metadataText = Text(
      '$username · $date · ${readMinutes(content)} min read',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.caption,
    );

    return Container(
      height: desktopHeight,
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(color: AppColors.ink, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.ink, offset: Offset(3, 3)),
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
                  border: Border.all(color: AppColors.ink, width: 2),
                ),
                child: AspectRatio(
                  aspectRatio: featured ? 2 : 16 / 9,
                  child: Image.network(
                    imageUrl!,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey.shade200,
                      child: const Icon(
                        Icons.broken_image,
                        color: AppColors.ink,
                      ),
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
          if (displayEyebrow != null) ...[
            BugleEyebrow(displayEyebrow),
            const SizedBox(height: 8),
          ],
          titleText,
          const SizedBox(height: 8),
          subtitleText,
          const SizedBox(height: 10),
          metadataText,
          if (desktopHeight != null) const Spacer(),
          const SizedBox(height: 16),
          if (allowReactions)
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                _buildInteractionButton(
                  context: context,
                  label: 'HERO!',
                  count: heroCount,
                  isSymbiote: false,
                  isActive: userVote == 'hero',
                  activeColor: AppColors.spideyRed,
                  onTap: () => context
                      .read<PostProvider>()
                      .toggleInteraction(id, 'hero'),
                ),
                const SizedBox(width: 8),
                _buildInteractionButton(
                  context: context,
                  label: 'MENACE!',
                  count: menaceCount,
                  isSymbiote: true,
                  isActive: userVote == 'menace',
                  activeColor: AppColors.ink,
                  onTap: () => context
                      .read<PostProvider>()
                      .toggleInteraction(id, 'menace'),
                ),
              ],
            ),
          const SizedBox(height: 14),
          Text(
            'Read the story →',
            style: AppTextStyles.button.copyWith(color: AppColors.spideyBlue),
          ),
          if (isLoggedIn &&
              authorId == Supabase.instance.client.auth.currentUser?.id)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.edit,
                      size: 16,
                      color: AppColors.ink,
                    ),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CreatePostScreen(
                            id: id,
                            title: title,
                            subtitle: subtitle,
                            content: content,
                            imageUrl: imageUrl,
                            category: category,
                            allowReactions: allowReactions,
                          ),
                        ),
                      );
                      if (!context.mounted) return;
                      onRefresh();
                    },
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.delete,
                      size: 16,
                      color: AppColors.spideyRed,
                    ),
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          backgroundColor: AppColors.newsprint,
                          shape: const RoundedRectangleBorder(
                            side: BorderSide(color: AppColors.ink, width: 2),
                          ),
                          title: Text(
                            'REDACT STORY?',
                            style: GoogleFonts.bebasNeue(fontSize: 24),
                          ),
                          content: const Text(
                            'This action will permanently delete this article.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text(
                                'CANCEL',
                                style: TextStyle(color: AppColors.ink),
                              ),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.ink,
                              ),
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('DELETE'),
                            ),
                          ],
                        ),
                      );
                      if (!context.mounted) return;
                      if (confirm == true) {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await context.read<PostProvider>().deletePost(id);
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Story deleted.')),
                          );
                        } catch (_) {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Could not delete the story.'),
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    return cardContent;
  }

  Widget _buildInteractionButton({
    required BuildContext context,
    required String label,
    required int count,
    required bool isSymbiote,
    required bool isActive,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    final showActive = isLoggedIn && isActive;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: isLoggedIn
          ? onTap
          : () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('CITIZEN: YOU MUST LOGIN TO VOTE!'),
                ),
              );
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: showActive ? activeColor : AppColors.paper,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.ink, width: 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink,
              offset: showActive ? const Offset(1, 1) : const Offset(3, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixelSpideyIcon(size: 18, isSymbiote: isSymbiote),
            const SizedBox(width: 6),
            Text(
              '$label $count',
              style: GoogleFonts.bebasNeue(
                fontSize: 14,
                color: showActive ? AppColors.paper : AppColors.ink,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
