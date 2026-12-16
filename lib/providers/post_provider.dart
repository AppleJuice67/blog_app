import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PostProvider extends ChangeNotifier {
  SupabaseClient get _db => Supabase.instance.client;

  List<Map<String, dynamic>> posts = [];

  /// The story currently open on the details screen. Kept here so reaction
  /// updates reach it even when it is not part of the current feed page.
  Map<String, dynamic>? activePost;

  int currentPage = 0;
  int pageSize = 5;

  /// Number of stories matching the current filters (all pages).
  int totalCount = 0;

  int get totalPages => totalCount == 0 ? 1 : (totalCount / pageSize).ceil();

  /// Changes how many stories one page holds (the layouts differ per theme).
  Future<void> setPageSize(int size) async {
    if (size == pageSize) return;
    pageSize = size;
    currentPage = 0;
    await _fetchSafely();
  }

  /// True when at least one more page exists after [currentPage].
  bool hasMore = false;
  bool isLoading = false;
  Object? lastError;

  String searchQuery = '';
  String? categoryFilter;

  // ---------------------------------------------------------------- paging

  Future<void> nextPage() async {
    if (!hasMore || isLoading) return;
    currentPage++;
    await _fetchSafely();
  }

  Future<void> previousPage() async {
    if (currentPage == 0 || isLoading) return;
    currentPage--;
    await _fetchSafely();
  }

  Future<void> _fetchSafely() async {
    try {
      await fetchPosts();
    } catch (_) {
      // lastError is already set and listeners notified by fetchPosts.
    }
  }

  // --------------------------------------------------------------- filters

  Future<void> setSearch(String query) async {
    final cleaned = query.trim();
    if (cleaned == searchQuery) return;
    searchQuery = cleaned;
    currentPage = 0;
    await _fetchSafely();
  }

  Future<void> setCategory(String? category) async {
    if (category == categoryFilter) return;
    categoryFilter = category;
    currentPage = 0;
    await _fetchSafely();
  }

  Future<void> clearFilters() async {
    searchQuery = '';
    categoryFilter = null;
    currentPage = 0;
    await _fetchSafely();
  }

  bool get hasActiveFilters => searchQuery.isNotEmpty || categoryFilter != null;

  // ----------------------------------------------------------------- reads

  /// Loads the current page of stories. Throws on failure so callers can show
  /// an error state; the provider also records it in [lastError].
  Future<void> fetchPosts() async {
    isLoading = true;
    lastError = null;
    notifyListeners();

    try {
      final from = currentPage * pageSize;
      // Ask for one extra row so we know whether a next page exists.
      final to = from + pageSize;

      final rows = await _filtered(
        _db.from('posts').select(),
      ).order('id', ascending: false).range(from, to);
      final idRows = await _filtered(_db.from('posts').select('id'));
      totalCount = idRows.length;

      final fetched = rows.map((r) => Map<String, dynamic>.from(r)).toList();
      hasMore = fetched.length > pageSize;
      final page = fetched.take(pageSize).toList();

      await _decorate(page);
      posts = page;
    } catch (e) {
      lastError = e;
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  PostgrestFilterBuilder<List<Map<String, dynamic>>> _filtered(
    PostgrestFilterBuilder<List<Map<String, dynamic>>> query,
  ) {
    if (categoryFilter != null) {
      query = query.eq('category', categoryFilter!);
    }
    if (searchQuery.isNotEmpty) {
      // Strip characters that have meaning inside a PostgREST `or` filter.
      final term = searchQuery.replaceAll(RegExp(r'[,()%*\\]'), ' ').trim();
      if (term.isNotEmpty) {
        query = query.or(
          'title.ilike.%$term%,subtitle.ilike.%$term%,content.ilike.%$term%',
        );
      }
    }
    return query;
  }

  /// Loads a single story by id (used for deep links and refreshes).
  Future<Map<String, dynamic>?> fetchPostById(int id) async {
    final row = await _db.from('posts').select().eq('id', id).maybeSingle();
    if (row == null) return null;
    final post = Map<String, dynamic>.from(row);
    await _decorate([post]);
    activePost = post;
    notifyListeners();
    return post;
  }

  /// Adds author name and cover image to [items] using a
  /// handful of batched queries instead of several queries per story.
  Future<void> _decorate(List<Map<String, dynamic>> items) async {
    if (items.isEmpty) return;

    final ids = items.map((p) => p['id']).toList();
    final userIds = items
        .map((p) => p['user_id'])
        .whereType<String>()
        .toSet()
        .toList();

    final imagesFuture = _db
        .from('post_images')
        .select('post_id, image_url')
        .inFilter('post_id', ids);

    final profilesFuture = userIds.isEmpty
        ? Future.value(<dynamic>[])
        : _db.from('profiles').select('id, username').inFilter('id', userIds);

    final results = await Future.wait<dynamic>([imagesFuture, profilesFuture]);

    final coverByPost = <dynamic, String>{};
    for (final row in results[0] as List) {
      coverByPost.putIfAbsent(row['post_id'], () => row['image_url'] as String);
    }
    final nameByUser = <dynamic, String>{
      for (final row in results[1] as List)
        row['id']: (row['username'] as String?) ?? 'Unknown User',
    };

    for (final post in items) {
      final id = post['id'];
      post['image_url'] = coverByPost[id];
      post['username'] = nameByUser[post['user_id']] ?? 'Unknown User';
    }
  }

  // ---------------------------------------------------------------- writes

  Future<void> deletePost(int postId) async {
    await _db.from('posts').delete().eq('id', postId);
    // Reload; step back a page if we just emptied the last one.
    try {
      await fetchPosts();
      if (posts.isEmpty && currentPage > 0) {
        currentPage--;
        await fetchPosts();
      }
    } catch (_) {}
  }

  Future<void> createPost({
    required String title,
    required String subtitle,
    required String content,
    required List<String> imageUrls,
    String? category,
    bool allowReactions = true,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw const AuthException('Please sign in to publish a story.');
    }

    final post = await _db
        .from('posts')
        .insert({
          'title': title.trim(),
          'subtitle': subtitle.trim(),
          'content': content.trim(),
          'user_id': user.id,
          'category': category,
          'allow_reactions': allowReactions,
        })
        .select()
        .single();

    final postId = post['id'];

    if (imageUrls.isNotEmpty) {
      await _db.from('post_images').insert([
        for (final url in imageUrls) {'post_id': postId, 'image_url': url},
      ]);
    }

    currentPage = 0;
    try {
      await fetchPosts();
    } catch (_) {}
  }

  Future<void> updatePost({
    required int id,
    required String title,
    required String subtitle,
    required String content,
    String? category,
    bool allowReactions = true,
  }) async {
    await _db
        .from('posts')
        .update({
          'title': title.trim(),
          'subtitle': subtitle.trim(),
          'content': content.trim(),
          'category': category,
          'allow_reactions': allowReactions,
        })
        .eq('id', id);

    try {
      await fetchPosts();
    } catch (_) {}
  }
}
