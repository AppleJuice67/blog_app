import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../constants/story_categories.dart';
import '../providers/auth_provider.dart';
import '../providers/post_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_eyebrow.dart';
import '../widgets/bugle/bugle_footer.dart';
import '../widgets/bugle/bugle_nav_bar.dart';
import '../widgets/bugle/bugle_story_cta.dart';
import '../widgets/bugle/bugle_web_divider.dart';
import '../widgets/post_card.dart';
import '../widgets/web_painter.dart';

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
    Future<void> onWriteStory() async {
      if (authProvider.isLoggedIn) {
        await context.push('/create-post');
        if (!mounted) return;
        await postProvider.fetchPosts();
      } else {
        context.push('/login');
      }
    }

    void onLogin() {
      context.push('/login');
    }

    void onJoin() {
      context.push('/register');
    }

    return Scaffold(
      backgroundColor: AppColors.newsprint,
      body: RefreshIndicator(
        onRefresh: _fetchPosts,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: BugleNavBar(
                isLoggedIn: authProvider.isLoggedIn,
                onLatestStories: _openLatestStories,
                onWriteStory: onWriteStory,
                onLogin: onLogin,
                onJoin: onJoin,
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
                        _buildHero(),
                        _buildFilters(postProvider),
                        _buildFeed(postProvider, authProvider, onWriteStory),
                        _buildPager(postProvider),
                        const SizedBox(height: 32),
                        BugleStoryCta(
                          isLoggedIn: authProvider.isLoggedIn,
                          onWriteStory: onWriteStory,
                          onJoin: onJoin,
                          onLogin: onLogin,
                        ),
                        const SizedBox(height: 32),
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
      floatingActionButton: authProvider.isLoggedIn
          ? FloatingActionButton(
              onPressed: () async {
                await context.push('/create-post');
                if (!mounted) return;
                await postProvider.fetchPosts();
              },
              backgroundColor: AppColors.spideyRed,
              shape: const CircleBorder(
                side: BorderSide(color: AppColors.ink, width: 2),
              ),
              child: const Icon(Icons.add, color: AppColors.paper),
            )
          : null,
    );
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
      _FeedStatus.loading => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            const CircularProgressIndicator(color: AppColors.spideyRed),
            const SizedBox(height: 12),
            Text('Waking up the Daily Bugle…', style: AppTextStyles.body),
          ],
        ),
      ),
      _FeedStatus.error => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Text(
              "We couldn't reach the newsstand.",
              textAlign: TextAlign.center,
              style: AppTextStyles.headline,
            ),
            const SizedBox(height: 8),
            Text(
              'Please check your connection and try again.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
            const SizedBox(height: 16),
            BugleButton(label: 'Retry', onPressed: _fetchPosts),
          ],
        ),
      ),
      _FeedStatus.ready when postProvider.isLoading => const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.spideyRed),
        ),
      ),
      _FeedStatus.ready when postProvider.hasActiveFilters => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Text('No stories match.', style: AppTextStyles.headline),
            const SizedBox(height: 8),
            Text(
              'Try a different search or category.',
              style: AppTextStyles.body,
            ),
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
            Text('No stories yet.', style: AppTextStyles.headline),
            const SizedBox(height: 8),
            Text('Be the first to write one.', style: AppTextStyles.body),
            const SizedBox(height: 16),
            BugleButton(label: 'Write a story', onPressed: onWriteStory),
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
              prefixIcon: const Icon(Icons.search, color: AppColors.ink),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close, color: AppColors.ink),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                        setState(() {});
                      },
                    ),
              filled: true,
              fillColor: AppColors.paper,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: AppColors.ink, width: 2),
              ),
              enabledBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: AppColors.ink, width: 2),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: AppColors.spideyBlue, width: 2),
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
                  selectedColor: AppColors.spideyRed,
                  backgroundColor: AppColors.paper,
                  shape: const RoundedRectangleBorder(
                    side: BorderSide(color: AppColors.ink, width: 1.5),
                  ),
                  labelStyle: AppTextStyles.button.copyWith(
                    fontSize: 15,
                    color: selected == category
                        ? AppColors.paper
                        : AppColors.ink,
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
        color: AppColors.paper,
        border: Border.all(color: AppColors.ink, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.ink, offset: Offset(4, 4)),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRect(
              child: CustomPaint(painter: WebPainter(color: Colors.black12)),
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
                  decoration: const BoxDecoration(
                    border: Border.symmetric(
                      horizontal: BorderSide(color: AppColors.ink, width: 2),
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
                            Text(date, style: AppTextStyles.caption),
                            const SizedBox(height: 4),
                            Text('PRICE 50¢', style: AppTextStyles.caption),
                          ],
                        );
                      }
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(date, style: AppTextStyles.caption),
                          Text('PRICE 50¢', style: AppTextStyles.caption),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Stay curious.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.display,
                ),
                Text(
                  'Read beyond the headline.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.display.copyWith(
                    color: AppColors.spideyRed,
                  ),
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
        final cardWidth = (constraints.maxWidth - 20) / 2;
        final desktopCardHeight = (cardWidth - 12) * 9 / 16 + 12 + 390;

        return Column(
          key: _storiesKey,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BugleEyebrow('THE LATEST STORIES'),
            const SizedBox(height: 8),
            const BugleWebDivider(),
            PostCard(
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
              allowReactions: (posts.first['allow_reactions'] as bool?) ?? true,
              featured: true,
              eyebrow: "THE EDITOR'S PICK",
            ),
            if (constraints.maxWidth >= 900)
              for (var index = 0; index < remainingPosts.length; index += 2)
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
                          remainingPosts[index],
                          postProvider,
                          authProvider,
                          desktopHeight: desktopCardHeight,
                        ),
                        const SizedBox.shrink(),
                        index + 1 < remainingPosts.length
                            ? _buildPostCard(
                                remainingPosts[index + 1],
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
              for (final post in remainingPosts)
                _buildPostCard(post, postProvider, authProvider),
          ],
        );
      },
    );
  }

  Widget _buildPostCard(
    Map<String, dynamic> post,
    PostProvider postProvider,
    AuthProvider authProvider, {
    double? desktopHeight,
  }) {
    return PostCard(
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
                  onPressed: postProvider.currentPage > 0 && !postProvider.isLoading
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
                  Text('Explore all stories', style: AppTextStyles.headline),
                  Text(
                    'Page ${postProvider.currentPage + 1}',
                    style: AppTextStyles.caption,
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
                      Text(
                        'Explore all stories',
                        style: AppTextStyles.headline,
                      ),
                      Text(
                        'Page ${postProvider.currentPage + 1}',
                        style: AppTextStyles.caption,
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
