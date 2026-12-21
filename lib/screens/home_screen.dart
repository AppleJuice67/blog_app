import 'dart:async';

import 'package:flutter/material.dart';
import '../widgets/now_note_card.dart';
import '../widgets/skeleton.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../constants/story_categories.dart';
import '../providers/auth_provider.dart';
import '../providers/post_provider.dart';
import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_eyebrow.dart';
import '../widgets/bugle/bugle_footer.dart';
import '../widgets/bugle/bugle_favourites.dart';
import '../widgets/bugle/bugle_in_brief.dart';
import '../widgets/bugle/bugle_nav_bar.dart';
import '../widgets/bugle/bugle_story_cta.dart';
import '../widgets/bugle/bugle_web_divider.dart';
import '../widgets/notebook/motion.dart';
import '../widgets/notebook/notebook_home_parts.dart';
import '../widgets/notebook/notebook_nav_bar.dart';
import '../widgets/post_card.dart';
import '../widgets/web_painter.dart';
import '../theme/app_theme.dart';

enum _FeedStatus { loading, ready, error }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scrollController = ScrollController();
  final _storiesKey = GlobalKey();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  _FeedStatus _feedStatus = _FeedStatus.loading;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchPosts();
    });
  }

  AppThemeId? _pageSizeFor;

  /// Each theme lays out a different number of stories per page.
  void _syncPageSize(AppTheme t) {
    if (_pageSizeFor == t.id) return;
    final first = _pageSizeFor == null;
    _pageSizeFor = t.id;
    final size = t.isNotebook ? 7 : 5;
    final provider = context.read<PostProvider>();
    if (first) {
      provider.pageSize = size; // the first fetch happens after this frame
    } else {
      provider.setPageSize(size).then((_) => _afterFeedChange());
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {}); // refresh the clear (x) button
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      await context.read<PostProvider>().setSearch(value);
      _afterFeedChange();
    });
  }

  void _clearFilters() {
    _searchController.clear();
    context.read<PostProvider>().clearFilters().then((_) => _afterFeedChange());
  }

  /// Syncs the local status with the provider after a filter/page change.
  void _afterFeedChange() {
    if (!mounted) return;
    setState(() {
      _feedStatus = context.read<PostProvider>().lastError == null
          ? _FeedStatus.ready
          : _FeedStatus.error;
    });
  }

  Future<void> _changePage(Future<void> Function() change) async {
    await change();
    _afterFeedChange();
    if (!mounted) return;
    await _openLatestStories();
  }

  Future<void> _openLatestStories() async {
    final storiesContext = _storiesKey.currentContext;
    if (storiesContext == null) return;

    await Scrollable.ensureVisible(
      storiesContext,
      duration: const Duration(milliseconds: 350),
      alignment: 0.08,
    );
  }

  Future<void> _fetchPosts() async {
    if (!mounted) return;
    setState(() {
      _feedStatus = _FeedStatus.loading;
    });

    try {
      await context.read<PostProvider>().fetchPosts();
      if (!mounted) return;
      setState(() {
        _feedStatus = _FeedStatus.ready;
      });
    } catch (error, stackTrace) {
      debugPrint('Could not load stories: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _feedStatus = _FeedStatus.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final postProvider = context.watch<PostProvider>();
    final authProvider = context.watch<AuthProvider>();
    _syncPageSize(context.t);
    Future<void> onWriteStory() async {
      if (!authProvider.isOwner) return;
      await context.push('/create-post');
      if (!mounted) return;
      try {
        await postProvider.fetchPosts();
      } catch (_) {}
    }

    if (context.t.isNotebook) {
      return _buildNotebook(postProvider, authProvider, onWriteStory);
    }

    return Scaffold(
      backgroundColor: context.t.background,
      body: RefreshIndicator(
        onRefresh: _fetchPosts,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: BugleNavBar(
                isLoggedIn: authProvider.isLoggedIn,
                isOwner: authProvider.isOwner,
                onLatestStories: _openLatestStories,
                onWriteStory: onWriteStory,
                onLogout: authProvider.logout,
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        StampIn(child: _buildHero()),
                        const NowNoteCard(),
                        FadeUp(
                          delay: const Duration(milliseconds: 260),
                          child: _buildFilters(postProvider),
                        ),
                        _buildFeed(postProvider, authProvider, onWriteStory),
                        if (postProvider.posts.isNotEmpty &&
                            postProvider.totalPages > 1)
                          _buildPager(postProvider),
                        const SizedBox(height: 32),
                        if (authProvider.isOwner) ...[
                          BugleStoryCta(onWriteStory: onWriteStory),
                          const SizedBox(height: 32),
                        ],
                        const BugleFooter(),
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: authProvider.isOwner
          ? FloatingActionButton(
              onPressed: onWriteStory,
              backgroundColor: context.t.accent,
              shape: CircleBorder(
                side: BorderSide(color: context.t.ink, width: 2),
              ),
              child: Icon(Icons.add, color: context.t.surface),
            )
          : null,
    );
  }

  // ------------------------------------------------------------- Notebook

  Widget _buildNotebook(
    PostProvider postProvider,
    AuthProvider authProvider,
    VoidCallback onWriteStory,
  ) {
    final t = context.t;
    final margin = notebookMargin(context);
    final showFeatured =
        postProvider.currentPage == 0 && !postProvider.hasActiveFilters;

    return Scaffold(
      backgroundColor: t.background,
      body: RefreshIndicator(
        onRefresh: _fetchPosts,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: NotebookNavBar(
                isLoggedIn: authProvider.isLoggedIn,
                isOwner: authProvider.isOwner,
                onStories: _openLatestStories,
                onWriteStory: onWriteStory,
                onLogout: authProvider.logout,
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: kNotebookMaxWidth,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: margin),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const NotebookHero(),
                        const NowNoteCard(),
                        FadeUp(
                          delay: const Duration(milliseconds: 300),
                          child: NotebookFilters(
                            controller: _searchController,
                            onSearchChanged: _onSearchChanged,
                            onClearSearch: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                            categories: kStoryCategories,
                            selected: postProvider.categoryFilter,
                            onCategory: (category) async {
                              await postProvider.setCategory(category);
                              _afterFeedChange();
                            },
                          ),
                        ),
                        KeyedSubtree(
                          key: _storiesKey,
                          child: _buildNotebookFeed(postProvider, showFeatured),
                        ),
                        if (postProvider.posts.isNotEmpty &&
                            postProvider.totalPages > 1)
                          NotebookPager(
                            page: postProvider.currentPage,
                            totalPages: postProvider.totalPages,
                            onPrevious:
                                postProvider.currentPage > 0 &&
                                    !postProvider.isLoading
                                ? () => _changePage(postProvider.previousPage)
                                : null,
                            onNext:
                                postProvider.hasMore && !postProvider.isLoading
                                ? () => _changePage(postProvider.nextPage)
                                : null,
                          ),
                        const SizedBox(height: 56),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              fillOverscroll: true,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: kNotebookMaxWidth,
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: margin),
                      child: NotebookFooter(
                        isLoggedIn: authProvider.isLoggedIn,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: authProvider.isOwner
          ? FloatingActionButton(
              tooltip: 'Write a story',
              onPressed: onWriteStory,
              backgroundColor: t.accent,
              foregroundColor: t.onAccent,
              elevation: 2,
              shape: const CircleBorder(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildNotebookFeed(PostProvider postProvider, bool showFeatured) {
    final t = context.t;
    if (postProvider.posts.isNotEmpty) {
      return NotebookStories(
        posts: postProvider.posts,
        showFeatured: showFeatured,
        total: postProvider.totalCount,
        onRefresh: () => postProvider.fetchPosts(),
      );
    }

    const spinner = FeedSkeleton();

    return switch (_feedStatus) {
      _FeedStatus.loading => spinner,
      _FeedStatus.error => NotebookEmptyState(
        title: "We couldn't load the stories",
        body: 'Please check your connection and try again.',
        actionLabel: 'Try again',
        onAction: _fetchPosts,
      ),
      _FeedStatus.ready when postProvider.isLoading => spinner,
      _FeedStatus.ready when postProvider.hasActiveFilters =>
        NotebookEmptyState(
          title: 'No stories match',
          body: 'Try a different search or category.',
          actionLabel: 'Clear filters',
          onAction: _clearFilters,
        ),
      _FeedStatus.ready => NotebookEmptyState(
        title: t.copy.emptyTitle,
        body: t.copy.emptyBody,
      ),
    };
  }

  Widget _buildFeed(
    PostProvider postProvider,
    AuthProvider authProvider,
    VoidCallback onWriteStory,
  ) {
    if (postProvider.posts.isNotEmpty) {
      return _buildStories(postProvider, authProvider);
    }

    return switch (_feedStatus) {
      _FeedStatus.loading => const FeedSkeleton(),
      _FeedStatus.error => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Text(
              "We couldn't reach the newsstand.",
              textAlign: TextAlign.center,
              style: context.t.headline,
            ),
            const SizedBox(height: 8),
            Text(
              'Please check your connection and try again.',
              textAlign: TextAlign.center,
              style: context.t.body,
            ),
            const SizedBox(height: 16),
            BugleButton(label: 'Retry', onPressed: _fetchPosts),
          ],
        ),
      ),
      _FeedStatus.ready when postProvider.isLoading => const FeedSkeleton(),
      _FeedStatus.ready when postProvider.hasActiveFilters => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Text('No stories match.', style: context.t.headline),
            const SizedBox(height: 8),
            Text('Try a different search or category.', style: context.t.body),
            const SizedBox(height: 16),
            BugleButton(
              label: 'Clear filters',
              variant: BugleButtonVariant.secondary,
              onPressed: _clearFilters,
            ),
          ],
        ),
      ),
      _FeedStatus.ready => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Text('No stories yet.', style: context.t.headline),
            const SizedBox(height: 8),
            Text('The first edition is on its way.', style: context.t.body),
          ],
        ),
      ),
    };
  }

  Widget _buildFilters(PostProvider postProvider) {
    final selected = postProvider.categoryFilter;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search the archives…',
              prefixIcon: Icon(Icons.search, color: context.t.ink),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: Icon(Icons.close, color: context.t.ink),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                        setState(() {});
                      },
                    ),
              filled: true,
              fillColor: context.t.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: context.t.ink, width: 2),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: context.t.ink, width: 2),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: context.t.link, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in [null, ...kStoryCategories])
                ChoiceChip(
                  label: Text((category ?? 'All').toUpperCase()),
                  selected: selected == category,
                  showCheckmark: false,
                  selectedColor: context.t.accent,
                  backgroundColor: context.t.surface,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: context.t.ink, width: 1.5),
                  ),
                  labelStyle: context.t.button.copyWith(
                    fontSize: 15,
                    color: selected == category
                        ? context.t.surface
                        : context.t.ink,
                  ),
                  onSelected: (_) async {
                    await postProvider.setCategory(category);
                    _afterFeedChange();
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      margin: const EdgeInsets.only(top: 24, bottom: 40),
      decoration: BoxDecoration(
        color: context.t.surface,
        border: Border.all(color: context.t.ink, width: 2),
        boxShadow: [BoxShadow(color: context.t.ink, offset: Offset(4, 4))],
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
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 36),
            child: Column(
              children: [
                const BugleEyebrow('THE INDEPENDENT EDITION'),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.symmetric(
                      horizontal: BorderSide(color: context.t.ink, width: 2),
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final date = DateFormat(
                        'EEEE, MMMM dd, yyyy',
                      ).format(DateTime.now()).toUpperCase();
                      if (constraints.maxWidth < 440) {
                        return Column(
                          children: [
                            Text(date, style: context.t.caption),
                            const SizedBox(height: 4),
                            Text(_issueLine(context), style: context.t.caption),
                          ],
                        );
                      }
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(date, style: context.t.caption),
                          Text(_issueLine(context), style: context.t.caption),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Stay curious.',
                  textAlign: TextAlign.center,
                  style: context.t.display,
                ),
                Text(
                  'Read beyond the headline.',
                  textAlign: TextAlign.center,
                  style: context.t.display.copyWith(color: context.t.accent),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStories(PostProvider postProvider, AuthProvider authProvider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final posts = postProvider.posts;
        final remainingPosts = posts.skip(1).toList();
        // Wide first page: the lead story sits beside an "In brief" column of
        // the next few headlines, and only stories past those fill the grid.
        final frontPage =
            constraints.maxWidth >= 900 &&
            postProvider.currentPage == 0 &&
            !postProvider.hasActiveFilters;
        final brief = frontPage
            ? remainingPosts.take(4).toList()
            : const <Map<String, dynamic>>[];
        final gridPosts = remainingPosts.skip(brief.length).toList();
        final cardWidth = (constraints.maxWidth - 20) / 2;
        final desktopCardHeight = (cardWidth - 12) * 9 / 16 + 12 + 390;

        return Column(
          key: _storiesKey,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BugleEyebrow('THE LATEST STORIES'),
            const SizedBox(height: 8),
            const BugleWebDivider(),
            _withInBrief(
              brief,
              posts,
              FadeUp(
                delay: const Duration(milliseconds: 340),
                child: PostCard(
                  id: posts.first['id'],
                  authorId: posts.first['user_id'] ?? '',
                  title: posts.first['title'] ?? '',
                  subtitle: posts.first['subtitle'] ?? '',
                  content: posts.first['content'] ?? '',
                  imageUrl: posts.first['image_url'],
                  createdAt: posts.first['created_at'],
                  username: posts.first['username'] ?? 'Unknown User',
                  isLoggedIn: authProvider.isLoggedIn,
                  onRefresh: postProvider.fetchPosts,
                  heroCount: posts.first['hero_count'] ?? 0,
                  menaceCount: posts.first['menace_count'] ?? 0,
                  userVote: posts.first['user_vote'],
                  category: posts.first['category'] as String?,
                  allowReactions:
                      (posts.first['allow_reactions'] as bool?) ?? true,
                  featured: true,
                  eyebrow: "THE EDITOR'S PICK",
                ),
              ),
            ),
            if (constraints.maxWidth >= 900)
              for (var index = 0; index < gridPosts.length; index += 2)
                Table(
                  columnWidths: const {
                    0: FlexColumnWidth(),
                    1: FixedColumnWidth(20),
                    2: FlexColumnWidth(),
                  },
                  children: [
                    TableRow(
                      children: [
                        _buildPostCard(
                          gridPosts[index],
                          postProvider,
                          authProvider,
                          desktopHeight: desktopCardHeight,
                        ),
                        const SizedBox.shrink(),
                        index + 1 < gridPosts.length
                            ? _buildPostCard(
                                gridPosts[index + 1],
                                postProvider,
                                authProvider,
                                desktopHeight: desktopCardHeight,
                              )
                            : const SizedBox.shrink(),
                      ],
                    ),
                  ],
                )
            else
              for (final post in gridPosts)
                _buildPostCard(post, postProvider, authProvider),
          ],
        );
      },
    );
  }

  /// "ISSUE NO. 3 · PRICE 50¢": the issue number is the story count.
  String _issueLine(BuildContext context) {
    // While filtering, the count is of matches, not the whole paper.
    final total = context.select<PostProvider, int>(
      (p) => p.hasActiveFilters ? 0 : p.totalCount,
    );
    return total > 0 ? 'ISSUE NO. $total · PRICE 50¢' : 'PRICE 50¢';
  }

  Widget _withInBrief(
    List<Map<String, dynamic>> brief,
    List<Map<String, dynamic>> all,
    Widget lead,
  ) {
    if (brief.isEmpty) return lead;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: lead),
        const SizedBox(width: 28),
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: FadeUp(
              delay: const Duration(milliseconds: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BugleInBrief(posts: brief),
                  BugleFavourites(posts: all),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPostCard(
    Map<String, dynamic> post,
    PostProvider postProvider,
    AuthProvider authProvider, {
    double? desktopHeight,
  }) {
    return FadeUp(
      delay: const Duration(milliseconds: 420),
      child: PostCard(
        id: post['id'],
        authorId: post['user_id'] ?? '',
        title: post['title'] ?? '',
        subtitle: post['subtitle'] ?? '',
        content: post['content'] ?? '',
        imageUrl: post['image_url'],
        createdAt: post['created_at'],
        username: post['username'] ?? 'Unknown User',
        isLoggedIn: authProvider.isLoggedIn,
        onRefresh: postProvider.fetchPosts,
        heroCount: post['hero_count'] ?? 0,
        menaceCount: post['menace_count'] ?? 0,
        userVote: post['user_vote'],
        category: post['category'] as String?,
        allowReactions: (post['allow_reactions'] as bool?) ?? true,
        desktopHeight: desktopHeight,
      ),
    );
  }

  Widget _buildPager(PostProvider postProvider) {
    return Column(
      children: [
        const BugleWebDivider(),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final controls = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                BugleButton(
                  label: 'Previous',
                  variant: BugleButtonVariant.secondary,
                  icon: Icons.arrow_back,
                  onPressed:
                      postProvider.currentPage > 0 && !postProvider.isLoading
                      ? () => _changePage(postProvider.previousPage)
                      : null,
                ),
                const SizedBox(width: 8),
                BugleButton(
                  label: 'Next',
                  variant: BugleButtonVariant.secondary,
                  icon: Icons.arrow_forward,
                  onPressed: postProvider.hasMore && !postProvider.isLoading
                      ? () => _changePage(postProvider.nextPage)
                      : null,
                ),
              ],
            );

            if (constraints.maxWidth < 620) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Explore all stories', style: context.t.headline),
                  Text(
                    'Page ${postProvider.currentPage + 1}',
                    style: context.t.caption,
                  ),
                  const SizedBox(height: 12),
                  controls,
                ],
              );
            }

            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Explore all stories', style: context.t.headline),
                      Text(
                        'Page ${postProvider.currentPage + 1}',
                        style: context.t.caption,
                      ),
                    ],
                  ),
                ),
                controls,
              ],
            );
          },
        ),
      ],
    );
  }
}
