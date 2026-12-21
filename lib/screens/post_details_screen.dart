import 'package:flutter/material.dart';
import '../utils/read_stories.dart';
import '../widgets/author_card.dart';
import '../utils/categories.dart';
import '../widgets/reaction_bar.dart';
import '../widgets/skeleton.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/auth_provider.dart';
import '../providers/post_provider.dart';
import '../utils/read_time.dart';
import '../utils/server_time.dart';
import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_eyebrow.dart';
import '../widgets/bugle/bugle_footer.dart';
import '../widgets/bugle/bugle_logo.dart';
import '../widgets/bugle/bugle_related_stories.dart';
import '../widgets/bugle/bugle_article.dart';
import '../widgets/night_toggle.dart';
import '../widgets/reading_overlay.dart';
import '../widgets/notebook/notebook_story_view.dart';
import '../widgets/web_painter.dart';
import 'create_post_screen.dart';
import 'not_found_screen.dart';
import '../theme/app_theme.dart';

class PostDetailsScreen extends StatefulWidget {
  final int postId;

  /// Story already known to the caller (from the feed). Shown immediately
  /// while the fresh copy loads; may be null for deep links.
  final Map<String, dynamic>? initialPost;

  const PostDetailsScreen({super.key, required this.postId, this.initialPost});

  @override
  State<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

enum _LoadState { loading, ready, notFound, error }

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  List<String> imageUrls = [];
  List<Map<String, dynamic>> imageRows = [];
  final ScrollController scrollController = ScrollController();
  StoryOutline? _outline;
  String? _outlineFor;

  StoryOutline _outlineOf(String content) {
    if (_outline == null || _outlineFor != content) {
      _outline = StoryOutline(content);
      _outlineFor = content;
    }
    return _outline!;
  }

  _LoadState _state = _LoadState.loading;

  @override
  void initState() {
    super.initState();
    if (widget.initialPost != null) {
      _state = _LoadState.ready;
      context.read<PostProvider>().activePost = widget.initialPost;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load();
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  String? _authorName(Map<String, dynamic> post) {
    final name = (post['username'] as String?)?.trim();
    return name == null || name.isEmpty || name == 'Unknown User' ? null : name;
  }

  Future<void> _load() async {
    final posts = context.read<PostProvider>();
    try {
      final post = await posts.fetchPostById(widget.postId);
      if (!mounted) return;
      if (post == null) {
        setState(() => _state = _LoadState.notFound);
        return;
      }
      ReadStories.mark(widget.postId);
      final data = await Supabase.instance.client
          .from('post_images')
          .select()
          .eq('post_id', widget.postId)
          .order('id', ascending: true);
      if (!mounted) return;
      setState(() {
        imageUrls = data.map<String>((e) => e['image_url'] as String).toList();
        imageRows = [
          for (final e in data)
            {'id': e['id'], 'url': e['image_url'] as String},
        ];
        _state = _LoadState.ready;
      });
      // Related stories come from the feed; make sure it has something.
      if (posts.posts.isEmpty) {
        try {
          await posts.fetchPosts();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Could not load story: $e');
      if (!mounted) return;
      if (widget.initialPost == null) {
        setState(() => _state = _LoadState.error);
      }
    }
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  Map<String, dynamic>? _currentPost(PostProvider provider) {
    final active = provider.activePost;
    if (active != null && active['id'] == widget.postId) return active;
    return widget.initialPost;
  }

  @override
  Widget build(BuildContext context) {
    final postProvider = context.watch<PostProvider>();
    final post = _currentPost(postProvider);

    if (_state == _LoadState.notFound) {
      return const NotFoundScreen(
        kind: NotFoundKind.story,
        headline: 'This story has been pulled.',
        message: 'It may have been deleted, or the link is wrong.',
      );
    }

    if (post == null) {
      return Scaffold(
        backgroundColor: context.t.background,
        appBar: _buildTopBar(null),
        body: Center(
          child: _state == _LoadState.error
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "We couldn't load this story.",
                        style: context.t.headline,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Please check your connection and try again.',
                        style: context.t.body,
                      ),
                      const SizedBox(height: 16),
                      BugleButton(
                        label: 'Retry',
                        onPressed: () {
                          setState(() => _state = _LoadState.loading);
                          _load();
                        },
                      ),
                    ],
                  ),
                )
              : const ArticleSkeleton(),
        ),
      );
    }

    final relatedPosts = postProvider.posts
        .where((p) => p['id'] != widget.postId)
        .take(3)
        .toList();

    final outline = _outlineOf((post['content'] as String?) ?? '');

    if (context.t.isNotebook) {
      final auth = context.watch<AuthProvider>();
      return Scaffold(
        backgroundColor: context.t.background,
        body: ReadingOverlay(
          controller: scrollController,
          outline: outline,
          child: RefreshIndicator(
            onRefresh: _load,
            child: SingleChildScrollView(
              controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              child: NotebookStoryView(
                post: post,
                imageUrls: imageUrls,
                related: relatedPosts,
                outline: outline,
                isLoggedIn: auth.isLoggedIn,
                isOwner: auth.isOwner,
                onBack: _goBack,
                onEdit: () => _editStory(post),
                onDelete: _deleteStory,
                onWriteStory: () => context.push('/create-post'),
                onLogout: auth.logout,
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: context.t.background,
      appBar: _buildTopBar(post),
      body: ReadingOverlay(
        controller: scrollController,
        outline: outline,
        child: RefreshIndicator(
          onRefresh: () async {
            await _load();
          },
          child: SingleChildScrollView(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildArticleHeader(post),
                      _buildArticle(post),
                      _filedBy(post),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 960),
                          child: Padding(
                            padding: const EdgeInsets.only(top: 12, bottom: 8),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: ReactionBar(
                                postId: widget.postId,
                                allowed:
                                    (post['allow_reactions'] as bool?) ?? true,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_authorName(post) != null) ...[
                        const SizedBox(height: 24),
                        AuthorCard(name: _authorName(post)!),
                      ],
                      if (relatedPosts.isNotEmpty) ...[
                        const SizedBox(height: 32),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: BugleRelatedStories(
                              posts: relatedPosts,
                              onTap: _openRelatedStory,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 32),
                      const BugleFooter(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildTopBar(Map<String, dynamic>? post) {
    final isOwner = post != null && context.watch<AuthProvider>().isOwner;

    return PreferredSize(
      preferredSize: const Size.fromHeight(72),
      child: Container(
        decoration: BoxDecoration(
          color: context.t.surface,
          border: Border(bottom: BorderSide(color: context.t.ink, width: 3)),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRect(
                child: CustomPaint(
                  painter: WebPainter(
                    color: context.t.ink.withValues(alpha: 0.07),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        TextButton(
                          onPressed: _goBack,
                          style: TextButton.styleFrom(
                            foregroundColor: context.t.ink,
                          ),
                          child: const Text('← Back to stories'),
                        ),
                        const Spacer(),
                        if (isOwner) ...[
                          IconButton(
                            tooltip: 'Edit story',
                            icon: Icon(Icons.edit, color: context.t.ink),
                            onPressed: () => _editStory(post),
                          ),
                          IconButton(
                            tooltip: 'Delete story',
                            icon: Icon(Icons.delete, color: context.t.accent),
                            onPressed: _deleteStory,
                          ),
                        ],
                        const NightToggle(),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => context.go('/'),
                          child: const BugleLogo(size: 28),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editStory(Map<String, dynamic> post) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreatePostScreen(
          id: widget.postId,
          title: post['title'] as String?,
          subtitle: post['subtitle'] as String?,
          content: post['content'] as String?,
          images: imageRows,
          category: post['category'] as String?,
          isPinned: (post['is_pinned'] as bool?) ?? false,
          allowReactions: (post['allow_reactions'] as bool?) ?? true,
        ),
      ),
    );
    if (!mounted) return;
    _load();
  }

  Future<void> _deleteStory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.t.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            context.t.isNotebook ? context.t.radiusCard : 0,
          ),
          side: BorderSide(
            color: context.t.isNotebook ? context.t.hairline : context.t.ink,
            width: context.t.isNotebook ? 1 : 2,
          ),
        ),
        title: Text(
          context.t.isNotebook ? 'Delete this story?' : 'REDACT STORY?',
          style: context.t.headline,
        ),
        content: const Text('This will permanently delete this story.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: context.t.ink),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: context.t.accent),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<PostProvider>().deletePost(widget.postId);
      messenger.showSnackBar(const SnackBar(content: Text('Story deleted.')));
      if (mounted) context.go('/');
    } catch (e) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete the story.')),
      );
    }
  }

  Widget _buildArticleHeader(Map<String, dynamic> post) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final createdAt = post['created_at'] as String?;
    final date = createdAt == null
        ? null
        : DateFormat('MMMM dd, yyyy').format(parseServerTime(createdAt));
    final content = (post['content'] as String?) ?? '';
    final username = post['username'] as String?;
    final category = displayCategories(post['category'] as String?);
    final metadata = [
      ?date,
      '${readMinutes(content)} min read',
    ].join('  ·  ').toUpperCase();
    final byline = username == null ? '' : 'BY ${username.toUpperCase()}';
    final titleSize = MediaQuery.sizeOf(context).width < 600 ? 40.0 : 64.0;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Padding(
          padding: const EdgeInsets.only(top: 32, bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (category != null && category.isNotEmpty) ...[
                BugleEyebrow(category.toUpperCase()),
                const SizedBox(height: 12),
              ],
              SelectableText(
                (post['title'] as String?) ?? '',
                style: context.t.display.copyWith(
                  fontSize: titleSize,
                  height: 0.98,
                ),
              ),
              if (((post['subtitle'] as String?) ?? '').isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  post['subtitle'],
                  style: context.t.bodyLarge.copyWith(
                    fontStyle: FontStyle.italic,
                    fontSize: wide ? 22 : 19,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: context.t.ink, width: 4),
                    bottom: BorderSide(color: context.t.ink),
                  ),
                ),
                child: Text(
                  [if (byline.isNotEmpty) byline, metadata].join('   |   '),
                  style: context.t.caption.copyWith(letterSpacing: 1.2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The newspaper sign-off under the story: who filed it, when, and where.
  Widget _filedBy(Map<String, dynamic> post) {
    final t = context.t;
    final createdAt = post['created_at'] as String?;
    final parts = [
      'FILED BY ${(_authorName(post) ?? 'THE EDITOR').toUpperCase()}',
      if (createdAt != null)
        DateFormat(
          'MMM d, yyyy',
        ).format(parseServerTime(createdAt)).toUpperCase(),
      if (displayCategories(post['category'] as String?) case final c?
          when c.isNotEmpty)
        c.toUpperCase(),
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 20),
          padding: const EdgeInsets.only(top: 8),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: t.ink)),
          ),
          child: Text(
            parts.join('  ·  '),
            style: t.caption.copyWith(letterSpacing: 1.4),
          ),
        ),
      ),
    );
  }

  Widget _buildArticle(Map<String, dynamic> post) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: BugleArticle(
            content: (post['content'] as String?) ?? '',
            imageUrls: imageUrls,
            outline: _outline,
          ),
        ),
      ),
    );
  }

  void _openRelatedStory(Map<String, dynamic> post) {
    context.pushReplacement('/post/${post['id']}', extra: post);
  }
}
