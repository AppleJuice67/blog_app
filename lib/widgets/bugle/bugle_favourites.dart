import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_theme.dart';
import '../../utils/story_reactions.dart';

/// The most-hearted stories first, ties kept in the order given, stories
/// with no hearts left out, at most [limit].
List<(Map<String, dynamic>, int)> rankFavourites(
  List<Map<String, dynamic>> posts,
  Map<int, int> hearts, {
  int limit = 3,
}) {
  final ranked = [
    for (final p in posts)
      if ((hearts[p['id']] ?? 0) > 0) (p, hearts[p['id']]!),
  ];
  // List.sort is not stable, so break ties by the original position.
  final order = {for (var i = 0; i < posts.length; i++) posts[i]['id']: i};
  ranked.sort((a, b) {
    final byHearts = b.$2.compareTo(a.$2);
    return byHearts != 0
        ? byHearts
        : order[a.$1['id']]!.compareTo(order[b.$1['id']]!);
  });
  return ranked.take(limit).toList();
}

/// "Readers' favourites": the front-page stories ranked by their hearts.
/// Uses the same read-only hearts lookup as the story page, and shows
/// nothing until at least one story has a heart.
class BugleFavourites extends StatefulWidget {
  const BugleFavourites({required this.posts, super.key});

  final List<Map<String, dynamic>> posts;

  @override
  State<BugleFavourites> createState() => _BugleFavouritesState();
}

class _BugleFavouritesState extends State<BugleFavourites> {
  List<(Map<String, dynamic>, int)> _top = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(BugleFavourites old) {
    super.didUpdateWidget(old);
    final ids = widget.posts.map((p) => p['id']).join(',');
    if (ids != old.posts.map((p) => p['id']).join(',')) _load();
  }

  Future<void> _load() async {
    final posts = widget.posts;
    final infos = await Future.wait([
      for (final p in posts)
        if (p['id'] is int)
          StoryReactions.info(p['id'] as int)
        else
          Future.value(null),
    ]);
    if (!mounted || !identical(posts, widget.posts)) return;
    final hearts = <int, int>{
      for (var i = 0; i < posts.length; i++)
        if (infos[i] case final info?) posts[i]['id'] as int: info.count,
    };
    setState(() => _top = rankFavourites(posts, hearts));
  }

  @override
  Widget build(BuildContext context) {
    if (_top.isEmpty) return const SizedBox.shrink();
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              "READERS' FAVOURITES",
              style: t.headline.copyWith(fontSize: 22, color: t.ink),
            ),
          ),
          const SizedBox(height: 6),
          Container(height: 3, color: t.ink),
          for (var i = 0; i < _top.length; i++)
            _Favourite(rank: i + 1, post: _top[i].$1, hearts: _top[i].$2),
        ],
      ),
    );
  }
}

class _Favourite extends StatelessWidget {
  const _Favourite({
    required this.rank,
    required this.post,
    required this.hearts,
  });

  final int rank;
  final Map<String, dynamic> post;
  final int hearts;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final title = (post['title'] as String?) ?? '';
    final label = hearts == 1 ? '1 heart' : '$hearts hearts';
    return Semantics(
      button: true,
      label: 'Number $rank: $title, $label',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => context.push('/post/${post['id']}', extra: post),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: t.ink.withValues(alpha: .35)),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 30,
                child: Text(
                  '$rank',
                  style: t.headline.copyWith(
                    fontSize: 30,
                    height: 1,
                    color: t.accent,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.headline.copyWith(fontSize: 18, height: 1.1),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.favorite, size: 13, color: t.accent),
                        const SizedBox(width: 4),
                        Text(label, style: t.caption),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
