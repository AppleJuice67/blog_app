import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/post_provider.dart';
import '../screens/create_post_screen.dart';
import '../theme/app_theme.dart';

/// Edit and delete buttons for one story. Renders nothing unless the signed-in
/// user is the author; the database enforces the same rule.
class OwnerActions extends StatelessWidget {
  const OwnerActions({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.content,
    required this.imageUrl,
    required this.category,
    required this.allowReactions,
    required this.onRefresh,
    super.key,
  });

  final int id;
  final String title;
  final String subtitle;
  final String content;
  final String? imageUrl;
  final String? category;
  final bool allowReactions;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    if (!context.watch<AuthProvider>().isOwner) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          IconButton(
            tooltip: 'Edit story',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.edit, size: 16, color: context.t.ink),
            onPressed: () async {
              final extras = await context.read<PostProvider>().editorExtras(id);
              if (!context.mounted) return;
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CreatePostScreen(
                    id: id,
                    title: title,
                    subtitle: subtitle,
                    content: content,
                    images: extras.images,
                    isPinned: extras.isPinned,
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
            tooltip: 'Delete story',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.delete, size: 16, color: context.t.accent),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final t = context.t;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: t.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.isNotebook ? t.radiusCard : 0),
          side: BorderSide(color: t.isNotebook ? t.hairline : t.ink, width: t.isNotebook ? 1 : 2),
        ),
        title: Text(
          t.isNotebook ? 'Delete this story?' : 'REDACT STORY?',
          style: t.headline.copyWith(fontSize: 24),
        ),
        content: const Text('This action will permanently delete this article.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('CANCEL', style: TextStyle(color: t.ink)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: t.ink),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
    if (!context.mounted || confirm != true) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<PostProvider>().deletePost(id);
      messenger.showSnackBar(const SnackBar(content: Text('Story deleted.')));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete the story.')),
      );
    }
  }
}
