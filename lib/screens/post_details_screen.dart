import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/story_limits.dart';
import '../providers/auth_provider.dart';
import '../providers/comment_provider.dart';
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
import '../widgets/pixel_spidey_icon.dart';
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
  final _commentController = TextEditingController();
  final _editController = TextEditingController();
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
      final comments = context.read<CommentProvider>();
      comments.reset();
      comments.loadComments(widget.postId);
      _load();
    });
  }

  @override
  void dispose() {
    _imagePageController.dispose();
    _commentController.dispose();
    _editController.dispose();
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
    final commentProvider = context.watch<CommentProvider>();
    final currentUser = Supabase.instance.client.auth.currentUser;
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
    final allowReactions = (post['allow_reactions'] as bool?) ?? true;

    return Scaffold(
      backgroundColor: AppColors.newsprint,
      appBar: _buildTopBar(post),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            context.read<CommentProvider>().loadComments(widget.postId),
            _load(),
          ]);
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
                    _buildReactionPanel(
                      post['hero_count'] as int? ?? 0,
                      post['menace_count'] as int? ?? 0,
                      post['user_vote'] as String?,
                      allowReactions,
                    ),
                    _buildComments(commentProvider, currentUser),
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
      bottomNavigationBar: _buildBottomInput(commentProvider, currentUser),
    );
  }

  PreferredSizeWidget _buildTopBar(Map<String, dynamic>? post) {
    final isOwner =
        post != null &&
        post['user_id'] != null &&
        post['user_id'] == Supabase.instance.client.auth.currentUser?.id;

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

  Widget _buildReactionPanel(
    int heroCount,
    int menaceCount,
    String? userVote,
    bool allowReactions,
  ) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.paper,
            border: Border.all(color: AppColors.ink, width: 2),
            boxShadow: const [
              BoxShadow(color: AppColors.ink, offset: Offset(4, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("What's your take?", style: AppTextStyles.headline),
              const SizedBox(height: 4),
              Text(
                'Join the conversation with your reaction.',
                style: AppTextStyles.caption,
              ),
              if (allowReactions) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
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
                          .toggleInteraction(widget.postId, 'hero'),
                    ),
                    _buildInteractionButton(
                      context: context,
                      label: 'MENACE!',
                      count: menaceCount,
                      isSymbiote: true,
                      isActive: userVote == 'menace',
                      activeColor: AppColors.ink,
                      onTap: () => context
                          .read<PostProvider>()
                          .toggleInteraction(widget.postId, 'menace'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Readers can react with Hero! or Menace!',
                  style: AppTextStyles.caption,
                ),
              ] else ...[
                const SizedBox(height: 16),
                Text(
                  'Reactions are turned off for this story.',
                  style: AppTextStyles.caption,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComments(CommentProvider provider, User? currentUser) {
    final comments = provider.comments;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Container(
          margin: const EdgeInsets.only(top: 32),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
          decoration: const BoxDecoration(
            color: AppColors.paper,
            border: Border(top: BorderSide(color: AppColors.ink, width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      'LETTERS TO THE EDITOR',
                      style: AppTextStyles.headline.copyWith(fontSize: 30),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    color: AppColors.ink,
                    child: Text(
                      '${comments.length}',
                      style: AppTextStyles.button.copyWith(
                        color: AppColors.paper,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const BugleWebDivider(),
              const SizedBox(height: 8),
              if (provider.isLoading && comments.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.spideyRed,
                    ),
                  ),
                )
              else if (provider.errorMessage != null && comments.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    children: [
                      Text(provider.errorMessage!, style: AppTextStyles.body),
                      const SizedBox(height: 8),
                      BugleButton(
                        label: 'Retry',
                        variant: BugleButtonVariant.secondary,
                        onPressed: () => provider.loadComments(widget.postId),
                      ),
                    ],
                  ),
                )
              else if (comments.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    currentUser == null
                        ? 'No comments yet. Sign in to be the first.'
                        : 'No comments yet. Be the first to weigh in.',
                    style: AppTextStyles.body,
                  ),
                )
              else
                ...comments.map(
                  (comment) =>
                      _buildCommentItem(comment, provider, currentUser),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCommentItem(
    Map<String, dynamic> comment,
    CommentProvider provider,
    User? currentUser,
  ) {
    final isAuthor =
        currentUser != null && comment['user_id'] == currentUser.id;
    final isEditing = provider.editingCommentId == comment['id'];
    final List<dynamic> commentImages =
        comment['comment_images'] as List? ?? [];
    final allCommentUrls = commentImages
        .map<String>((image) => image['image_url'] as String)
        .toList();

    final username = (comment['username'] ?? 'Unknown User').toString();
    final createdAt = comment['created_at'] as String?;
    final when = createdAt == null ? '' : timeAgo(parseServerTime(createdAt));

    // A letter, not a form: avatar + name + age, then the text at a
    // comfortable reading size, with a light rule between letters.
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isAuthor ? AppColors.spideyRed : AppColors.ink,
              border: Border.all(color: AppColors.ink, width: 1.5),
            ),
            child: Text(
              username.isEmpty ? '?' : username.characters.first.toUpperCase(),
              style: AppTextStyles.headline.copyWith(
                color: AppColors.paper,
                fontSize: 22,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: _commentBody(
              comment: comment,
              provider: provider,
              username: username,
              when: when,
              isAuthor: isAuthor,
              isEditing: isEditing,
              commentImages: commentImages,
              allCommentUrls: allCommentUrls,
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentBody({
    required Map<String, dynamic> comment,
    required CommentProvider provider,
    required String username,
    required String when,
    required bool isAuthor,
    required bool isEditing,
    required List<dynamic> commentImages,
    required List<String> allCommentUrls,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(
              username.toUpperCase(),
              style: AppTextStyles.headline.copyWith(
                fontSize: 18,
                letterSpacing: 1,
              ),
            ),
            if (isAuthor)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                color: AppColors.spideyRed,
                child: Text(
                  'YOU',
                  style: AppTextStyles.eyebrow.copyWith(
                    color: AppColors.paper,
                    fontSize: 11,
                  ),
                ),
              ),
            Text('· $when', style: AppTextStyles.caption),
          ],
        ),
        const SizedBox(height: 6),
        if (isEditing)
          _buildEditCommentField(comment, provider)
        else
          SelectableText(
            comment['comment'] ?? '',
            style: AppTextStyles.body.copyWith(
              fontSize: 17,
              height: 1.55,
              color: AppColors.ink,
            ),
          ),
        if (commentImages.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: commentImages.length,
                itemBuilder: (context, index) {
                  final image = commentImages[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => _showFullScreenImage(
                        context,
                        allCommentUrls,
                        index,
                        'comment_${comment['id']}_image',
                      ),
                      child: Hero(
                        tag: 'comment_${comment['id']}_image_$index',
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.ink, width: 1),
                          ),
                          child: Image.network(
                            image['image_url'],
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  width: 100,
                                  height: 100,
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.broken_image),
                                ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        if (isAuthor && !isEditing)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    provider.setEditingComment(comment['id']);
                    _editController.text = comment['comment'] ?? '';
                  },
                  icon: const Icon(Icons.edit_outlined, size: 14),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.mutedText,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.only(right: 12),
                    minimumSize: const Size(0, 28),
                  ),
                  label: const Text('EDIT'),
                ),
                TextButton.icon(
                  onPressed: () => _showDeleteConfirm(comment['id'], provider),
                  icon: const Icon(Icons.delete_outline, size: 14),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.spideyRed,
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(0, 28),
                  ),
                  label: const Text('DELETE'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  InputDecoration _fieldDecoration(String hint, {String? counter}) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
      borderSide: BorderSide(color: AppColors.ink, width: 1.5),
    );
    return InputDecoration(
      hintText: hint,
      counterText: counter,
      filled: true,
      fillColor: AppColors.paper,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: border,
      enabledBorder: border,
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: AppColors.spideyBlue, width: 2),
      ),
    );
  }

  Widget _buildEditCommentField(
    Map<String, dynamic> comment,
    CommentProvider provider,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _editController,
          maxLines: null,
          maxLength: kMaxCommentLength,
          decoration: _fieldDecoration('REVISE STATEMENT...'),
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton(
              onPressed: () async {
                final text = _editController.text.trim();
                if (text.isEmpty) return;
                final messenger = ScaffoldMessenger.of(context);
                final ok = await provider.updateComment(widget.postId, text);
                if (!ok) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Could not save your edit.')),
                  );
                }
              },
              style: TextButton.styleFrom(
                foregroundColor: AppColors.spideyBlue,
              ),
              child: const Text('SAVE'),
            ),
            TextButton(
              onPressed: provider.clearEditState,
              style: TextButton.styleFrom(foregroundColor: AppColors.ink),
              child: const Text('CANCEL'),
            ),
            TextButton.icon(
              onPressed: provider.pickEditImages,
              icon: const Icon(Icons.image_outlined, size: 16),
              style: TextButton.styleFrom(foregroundColor: AppColors.ink),
              label: Text(
                provider.selectedEditImages.isEmpty
                    ? 'ADD PHOTOS'
                    : '${provider.selectedEditImages.length} PHOTO(S)',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBottomInput(CommentProvider provider, User? currentUser) {
    if (provider.isEditing) return const SizedBox.shrink();

    final decoration = const BoxDecoration(
      color: AppColors.paper,
      border: Border(top: BorderSide(color: AppColors.ink, width: 2)),
    );

    if (currentUser == null) {
      return SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: decoration,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Sign in to react and comment.',
                  style: AppTextStyles.body,
                ),
              ),
              BugleButton(
                label: 'Sign in',
                onPressed: () => context.push('/login'),
              ),
            ],
          ),
        ),
      );
    }

    final photoCount = provider.selectedCommentImages.length;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: decoration,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: 'Attach photos',
                      icon: const Icon(
                        Icons.image_outlined,
                        color: AppColors.ink,
                      ),
                      onPressed: provider.isPosting
                          ? null
                          : provider.pickCommentImages,
                    ),
                    if (photoCount > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: GestureDetector(
                          onTap: provider.removeCommentImages,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: AppColors.spideyRed,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '$photoCount',
                              style: const TextStyle(
                                color: AppColors.paper,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    maxLength: kMaxCommentLength,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                    decoration: _fieldDecoration(
                      'SUBMIT YOUR REPORT...',
                      counter: '',
                    ),
                  ),
                ),
                provider.isPosting
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.spideyBlue,
                          ),
                        ),
                      )
                    : IconButton(
                        tooltip: 'Post comment',
                        icon: const Icon(
                          Icons.send,
                          color: AppColors.spideyBlue,
                        ),
                        onPressed: _submitComment,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context.read<CommentProvider>().addComment(
      widget.postId,
      text,
    );
    if (!mounted) return;
    if (ok) {
      _commentController.clear();
    } else {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not post your comment. Please try again.'),
        ),
      );
    }
  }

  Future<void> _showDeleteConfirm(
    int commentId,
    CommentProvider provider,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.newsprint,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: AppColors.ink, width: 2),
        ),
        title: Text('REDACT COMMENT?', style: AppTextStyles.headline),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.ink),
            child: const Text('NO'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.spideyRed),
            child: const Text('YES'),
          ),
        ],
      ),
    );
    if (!mounted || shouldDelete != true) return;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await provider.deleteComment(commentId, widget.postId);
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete the comment.')),
      );
    }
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

  Widget _buildInteractionButton({
    required BuildContext context,
    required String label,
    required int count,
    required bool isSymbiote,
    required bool isActive,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    final isLoggedIn = context.watch<AuthProvider>().isLoggedIn;
    final showActive = isLoggedIn && isActive;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: isLoggedIn
          ? onTap
          : () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('CITIZEN: YOU MUST LOGIN TO VOTE!'),
                  action: SnackBarAction(
                    label: 'SIGN IN',
                    onPressed: () => context.push('/login'),
                  ),
                ),
              );
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
            PixelSpideyIcon(size: 20, isSymbiote: isSymbiote),
            const SizedBox(width: 8),
            Text(
              '$label $count',
              style: GoogleFonts.bebasNeue(
                fontSize: 16,
                color: showActive ? AppColors.paper : AppColors.ink,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
