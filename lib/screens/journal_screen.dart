import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../utils/categories.dart';
import '../utils/journal_groups.dart';
import '../utils/server_time.dart';
import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_footer.dart';
import '../widgets/bugle/bugle_nav_bar.dart';
import '../widgets/notebook/notebook_home_parts.dart';
import '../widgets/notebook/notebook_nav_bar.dart';
import '../widgets/read_badge.dart';
import '../widgets/skeleton.dart';

/// Every story on one page, grouped by month: a table of contents for the
/// journal. Reads its own short list so the home page's paging and filters
/// are left alone.
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  List<Map<String, dynamic>>? _rows;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final data = await Supabase.instance.client
          .from('posts')
          .select('id, title, created_at, category')
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(
        () => _rows = data.map((r) => Map<String, dynamic>.from(r)).toList(),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final auth = context.watch<AuthProvider>();
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final margin = t.isNotebook ? notebookMargin(context) : 20.0;

    final nav = t.isNotebook
        ? NotebookNavBar(
            isLoggedIn: auth.isLoggedIn,
            isOwner: auth.isOwner,
            onJournal: true,
            onStories: () => context.go('/'),
            onWriteStory: () => context.push('/create-post'),
            onLogout: auth.logout,
          )
        : BugleNavBar(
            isLoggedIn: auth.isLoggedIn,
            isOwner: auth.isOwner,
            onLatestStories: () => context.go('/'),
            onWriteStory: () => context.push('/create-post'),
            onLogout: auth.logout,
          );

    final count = _rows?.length;
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            t.isNotebook ? 'All entries' : 'The Archive',
            style: t.isNotebook
                ? t.headline.copyWith(
                    fontSize: wide ? 44 : 34,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.02 * 44,
                  )
                : t.display.copyWith(fontSize: wide ? 64 : 48),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          count == null
              ? 'Every story, newest first.'
              : '$count ${count == 1 ? 'story' : 'stories'}, newest first.',
          style: t.isNotebook ? t.body.copyWith(color: t.muted) : t.body,
        ),
      ],
    );

    Widget body;
    if (_failed) {
      body = _Message(
        text: 'The list could not load. Check your connection and try again.',
        onRetry: _load,
      );
    } else if (_rows == null) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < 5; i++) ...[
            const SizedBox(height: 22),
            SkeletonBlock(width: i.isEven ? 320 : 240, height: 18),
          ],
        ],
      );
    } else if (_rows!.isEmpty) {
      body = const _Message(text: 'No stories yet.');
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final month in groupByMonth(_rows!)) _MonthGroup(month: month),
        ],
      );
    }

    return Scaffold(
      backgroundColor: t.background,
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: nav),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      margin,
                      wide ? 56 : 32,
                      margin,
                      56,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [header, const SizedBox(height: 16), body],
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: t.isNotebook
                  ? Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: kNotebookMaxWidth,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: margin),
                            child: NotebookFooter(isLoggedIn: auth.isLoggedIn),
                          ),
                        ),
                      ),
                    )
                  : Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1100),
                        child: const SizedBox(
                          width: double.infinity,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20),
                            child: BugleFooter(),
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
}

class _MonthGroup extends StatelessWidget {
  const _MonthGroup({required this.month});

  final JournalMonth month;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              t.isNotebook ? month.label : month.label.toUpperCase(),
              style: t.isNotebook
                  ? t.caption.copyWith(fontWeight: FontWeight.w600)
                  : t.eyebrow,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: t.isNotebook ? 1 : 2,
            color: t.isNotebook ? t.hairline : t.ink,
          ),
          for (final entry in month.entries) _EntryRow(post: entry),
        ],
      ),
    );
  }
}

class _EntryRow extends StatefulWidget {
  const _EntryRow({required this.post});

  final Map<String, dynamic> post;

  @override
  State<_EntryRow> createState() => _EntryRowState();
}

class _EntryRowState extends State<_EntryRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final post = widget.post;
    final id = post['id'] as int;
    final title = (post['title'] as String?) ?? '';
    final created = post['created_at'] as String?;
    final date = created == null
        ? ''
        : DateFormat('MMM d').format(parseServerTime(created));
    final category = displayCategories(post['category'] as String?);

    final titleStyle = t.isNotebook
        ? t.headline.copyWith(fontSize: 20, fontWeight: FontWeight.w500)
        : t.headline.copyWith(fontSize: 24, height: 1.05);

    return Semantics(
      button: true,
      label: 'Read story: $title',
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: InkWell(
          onTap: () => context.push('/post/$id'),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: t.isNotebook
                      ? t.hairline
                      : t.ink.withValues(alpha: .3),
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: titleStyle.copyWith(
                          color: _hover ? t.link : t.ink,
                        ),
                      ),
                      if (category != null && category.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          t.isNotebook ? category : category.toUpperCase(),
                          style: t.isNotebook ? t.caption : t.eyebrow,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      date,
                      style: t.caption.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 6),
                    ReadBadge(postId: id),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: t.body),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            t.isNotebook
                ? FilledButton(
                    onPressed: onRetry,
                    child: const Text('Try again'),
                  )
                : BugleButton(label: 'Try again', onPressed: onRetry),
          ],
        ],
      ),
    );
  }
}
