import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/auth_provider.dart';
import '../providers/post_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/read_time.dart';
import '../utils/server_time.dart';
import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_eyebrow.dart';
import '../widgets/bugle/bugle_footer.dart';
import '../widgets/bugle/bugle_logo.dart';
import '../widgets/bugle/bugle_related_stories.dart';
import '../widgets/bugle/bugle_web_divider.dart';
import '../widgets/web_painter.dart';
import 'create_post_screen.dart';
import 'not_found_screen.dart';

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
  final ScrollController scrollController = ScrollController();
  final PageController _imagePageController = PageController();
  int _currentImageIndex = 0;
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
    _imagePageController.dispose();
    scrollController.dispose();
    super.dispose();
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
      final data = await Supabase.instance.client
          .from('post_images')
          .select()
          .eq('post_id', widget.postId);
      if (!mounted) return;
      setState(() {
        imageUrls = data.map<String>((e) => e['image_url'] as String).toList();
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
        headline: 'This story has been pulled.',
        message: 'It may have been deleted, or the link is wrong.',
      );
    }

    if (post == null) {
      return Scaffold(
        backgroundColor: AppColors.newsprint,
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
                        style: AppTextStyles.headline,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Please check your connection and try again.',
                        style: AppTextStyles.body,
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
              : const CircularProgressIndicator(color: AppColors.spideyRed),
        ),
      );
    }

    final relatedPosts = postProvider.posts
        .where((p) => p['id'] != widget.postId)
        .take(3)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.newsprint,
      appBar: _buildTopBar(post),
      body: RefreshIndicator(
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
                    if (imageUrls.isNotEmpty) _buildGallery(),
                    _buildArticleBody(post),
                    if (relatedPosts.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 720),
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
    );
  }

  PreferredSizeWidget _buildTopBar(Map<String, dynamic>? post) {
    final isOwner = post != null && context.watch<AuthProvider>().isOwner;

    return PreferredSize(
      preferredSize: const Size.fromHeight(72),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.paper,
          border: Border(bottom: BorderSide(color: AppColors.ink, width: 3)),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRect(
                child: CustomPaint(painter: WebPainter(color: Colors.black12)),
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
                            foregroundColor: AppColors.ink,
                          ),
                          child: const Text('← Back to stories'),
                        ),
                        const Spacer(),
                        if (isOwner) ...[
                          IconButton(
                            tooltip: 'Edit story',
                            icon: const Icon(Icons.edit, color: AppColors.ink),
                            onPressed: () => _editStory(post),
                          ),
                          IconButton(
                            tooltip: 'Delete story',
                            icon: const Icon(
                              Icons.delete,
                              color: AppColors.spideyRed,
                            ),
                            onPressed: _deleteStory,
                          ),
                        ],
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
          imageUrl: imageUrls.isEmpty ? null : imageUrls.first,
          category: post['category'] as String?,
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
        backgroundColor: AppColors.newsprint,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: AppColors.ink, width: 2),
        ),
        title: Text('REDACT STORY?', style: AppTextStyles.headline),
        content: const Text('This will permanently delete this story.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.ink),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.spideyRed),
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

  Future<void> _shareStory(Map<String, dynamic> post) async {
    final title = post['title'] ?? '';
    final text = kIsWeb
        ? '$title\n${Uri.base.origin}${Uri.base.path}#/post/${widget.postId}'
        : '$title — ${post['subtitle'] ?? ''}';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(kIsWeb ? 'Story link copied.' : 'Story copied.')),
    );
  }

  Widget _buildArticleHeader(Map<String, dynamic> post) {
    final createdAt = post['created_at'] as String?;
    final date = createdAt == null
        ? null
        : DateFormat('MMMM dd, yyyy').format(parseServerTime(createdAt));
    final content = (post['content'] as String?) ?? '';
    final username = post['username'] as String?;
    final category = (post['category'] as String?)?.trim();
    final metadata = [
      if (username != null) 'By $username',
      if (date != null) date,
      '${readMinutes(content)} min read',
    ].join('  ·  ');
    final titleSize = MediaQuery.sizeOf(context).width < 600 ? 34.0 : 48.0;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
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
                style: AppTextStyles.display.copyWith(
                  fontSize: titleSize,
                  height: 1.05,
                ),
              ),
              if (((post['subtitle'] as String?) ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(post['subtitle'], style: AppTextStyles.bodyLarge),
              ],
              const SizedBox(height: 16),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(metadata, style: AppTextStyles.caption),
                  TextButton.icon(
                    onPressed: () => _shareStory(post),
                    icon: const Icon(Icons.share, size: 16),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.spideyBlue,
                    ),
                    label: const Text('Share'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const BugleWebDivider(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGallery() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.ink, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.ink, offset: Offset(4, 4)),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 460),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                PageView.builder(
                  controller: _imagePageController,
                  onPageChanged: (index) {
                    setState(() {
                      _currentImageIndex = index;
                    });
                  },
                  itemCount: imageUrls.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () => _showFullScreenImage(
                        context,
                        imageUrls,
                        index,
                        'gallery_image',
                      ),
                      child: Hero(
                        tag: 'gallery_image_$index',
                        child: Image.network(
                          imageUrls[index],
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) =>
                              progress == null
                              ? child
                              : Container(
                                  color: Colors.grey.shade200,
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                      color: AppColors.spideyRed,
                                    ),
                                  ),
                                ),
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                color: Colors.grey.shade200,
                                child: const Icon(
                                  Icons.broken_image,
                                  color: AppColors.ink,
                                ),
                              ),
                        ),
                      ),
                    );
                  },
                ),
                if (imageUrls.length > 1)
                  Positioned(
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      color: AppColors.spideyBlue,
                      child: Text(
                        '${_currentImageIndex + 1} OF ${imageUrls.length} PHOTOS',
                        style: const TextStyle(
                          color: AppColors.paper,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildArticleBody(Map<String, dynamic> post) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: SizedBox(
            width: double.infinity,
            child: SelectableText(
              (post['content'] as String?) ?? '',
              textAlign: TextAlign.start,
              style: AppTextStyles.bodyLarge.copyWith(
                fontSize: 18,
                height: 1.7,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openRelatedStory(Map<String, dynamic> post) {
    context.pushReplacement('/post/${post['id']}', extra: post);
  }

  void _showFullScreenImage(
    BuildContext context,
    List<String> urls,
    int initialIndex,
    String tagPrefix,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => Scaffold(
          backgroundColor: AppColors.ink,
          appBar: AppBar(
            backgroundColor: AppColors.ink,
            foregroundColor: AppColors.paper,
            elevation: 0,
          ),
          body: PageView.builder(
            itemCount: urls.length,
            controller: PageController(initialPage: initialIndex),
            itemBuilder: (context, index) {
              return InteractiveViewer(
                minScale: 0.5,
                maxScale: 4,
                child: Center(
                  child: Hero(
                    tag: '${tagPrefix}_$index',
                    child: Image.network(
                      urls[index],
                      fit: BoxFit.contain,
                      width: double.infinity,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
