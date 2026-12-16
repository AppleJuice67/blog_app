import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../utils/server_time.dart';
import '../widgets/notebook/notebook_home_parts.dart';
import '../widgets/notebook/notebook_nav_bar.dart';

/// One line in the archive.
class ArchiveEntry {
  const ArchiveEntry({
    required this.id,
    required this.title,
    required this.date,
    this.category,
  });

  final int id;
  final String title;
  final DateTime date;
  final String? category;
}

/// Stories grouped newest first: year, then month.
class ArchiveGroup {
  ArchiveGroup(this.year, this.month);
  final int year;
  final int month;
  final List<ArchiveEntry> entries = [];
}

/// Groups [entries] by year and month, newest first. Pure, so it is testable.
List<ArchiveGroup> groupArchive(List<ArchiveEntry> entries) {
  final sorted = [...entries]..sort((a, b) => b.date.compareTo(a.date));
  final groups = <ArchiveGroup>[];
  for (final e in sorted) {
    if (groups.isEmpty ||
        groups.last.year != e.date.year ||
        groups.last.month != e.date.month) {
      groups.add(ArchiveGroup(e.date.year, e.date.month));
    }
    groups.last.entries.add(e);
  }
  return groups;
}

/// Every story, by year and month. Reads only what the public can already see.
class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key});

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  List<ArchiveEntry>? _entries;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _failed = false;
      _entries = null;
    });
    try {
      final rows = await Supabase.instance.client
          .from('posts')
          .select('id,title,category,created_at')
          .order('created_at', ascending: false);
      final entries = <ArchiveEntry>[];
      for (final r in rows) {
        final created = r['created_at'] as String?;
        if (created == null) continue;
        entries.add(
          ArchiveEntry(
            id: r['id'] as int,
            title: (r['title'] as String?)?.trim().isNotEmpty == true
                ? r['title'] as String
                : 'Untitled',
            category: r['category'] as String?,
            date: parseServerTime(created),
          ),
        );
      }
      if (mounted) setState(() => _entries = entries);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final auth = context.watch<AuthProvider>();
    final margin = notebookMargin(context);

    final Widget body;
    if (_failed) {
      body = _Message(
        title: "Couldn't load the archive",
        text: 'Check your connection and try again.',
        action: 'Try again',
        onAction: _load,
      );
    } else if (_entries == null) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 80),
        child: Center(child: CircularProgressIndicator(color: t.accent)),
      );
    } else if (_entries!.isEmpty) {
      body = _Message(
        title: 'Nothing here yet',
        text: 'Stories will be listed here as they are published.',
        action: t.copy.backLink,
        onAction: () => context.go('/'),
      );
    } else {
      body = _List(groups: groupArchive(_entries!));
    }

    final content = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: Padding(
        padding: EdgeInsets.fromLTRB(margin > 24 ? 0 : 20, 48, margin > 24 ? 0 : 20, 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Archive',
                style: t.headline.copyWith(fontSize: 44, height: 1.1),
              ),
            ),
            if (_entries != null && _entries!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${_entries!.length} ${_entries!.length == 1 ? 'story' : 'stories'}, newest first.',
                style: t.body.copyWith(color: t.muted),
              ),
            ],
            const SizedBox(height: 32),
            body,
          ],
        ),
      ),
    );

    if (!t.isNotebook) {
      return Scaffold(
        backgroundColor: t.background,
        appBar: AppBar(
          backgroundColor: t.background,
          foregroundColor: t.ink,
          title: Text('ARCHIVE', style: t.eyebrow.copyWith(color: t.ink)),
        ),
        body: SingleChildScrollView(child: Center(child: content)),
      );
    }

    return Scaffold(
      backgroundColor: t.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            NotebookNavBar(
              isLoggedIn: auth.isLoggedIn,
              isOwner: auth.isOwner,
              archiveActive: true,
              onStories: () => context.go('/'),
              onWriteStory: () => context.push('/create-post'),
              onLogout: () => auth.logout(),
            ),
            content,
            Padding(
              padding: EdgeInsets.symmetric(horizontal: margin),
              child: NotebookFooter(isLoggedIn: auth.isLoggedIn),
            ),
          ],
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.groups});
  final List<ArchiveGroup> groups;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final children = <Widget>[];
    int? lastYear;
    for (final g in groups) {
      if (g.year != lastYear) {
        lastYear = g.year;
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 4),
            child: Semantics(
              header: true,
              child: Text('${g.year}', style: t.headline.copyWith(fontSize: 30)),
            ),
          ),
        );
      }
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 4),
          child: Text(
            DateFormat('MMMM').format(DateTime(g.year, g.month)).toUpperCase(),
            style: t.eyebrow.copyWith(color: t.muted),
          ),
        ),
      );
      for (final e in g.entries) {
        children.add(_Row(entry: e));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});
  final ArchiveEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return InkWell(
      onTap: () => context.push('/post/${entry.id}'),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: t.hairline)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: Text(
                DateFormat('d').format(entry.date),
                style: t.caption.copyWith(color: t.muted),
              ),
            ),
            Expanded(
              child: Text(
                entry.title,
                style: t.body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: t.ink,
                ),
              ),
            ),
            if (entry.category != null) ...[
              const SizedBox(width: 12),
              Text(entry.category!, style: t.caption.copyWith(color: t.muted)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.text,
    required this.action,
    required this.onAction,
  });
  final String title;
  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.headline.copyWith(fontSize: 24)),
          const SizedBox(height: 8),
          Text(text, style: t.body.copyWith(color: t.muted)),
          const SizedBox(height: 16),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: t.link,
              minimumSize: const Size(44, 44),
            ),
            child: Text(action),
          ),
        ],
      ),
    );
  }
}
