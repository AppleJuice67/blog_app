import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_theme.dart';
import '../utils/categories.dart';
import '../utils/read_time.dart';
import 'bugle/bugle_article.dart';
import 'bugle/bugle_eyebrow.dart';
import 'notebook/notebook_article.dart';

/// The editor's preview: the story exactly as readers will see it, in the
/// current look (RL Notes or Daily Bugle), including sub-headings, quotes and
/// photos. [imageUrls] may hold `data:` addresses for photos not yet uploaded.
class StoryPreview extends StatelessWidget {
  const StoryPreview({
    required this.title,
    required this.subtitle,
    required this.content,
    required this.imageUrls,
    this.category,
    super.key,
  });

  final String title;
  final String subtitle;
  final String content;
  final List<String> imageUrls;
  final String? category;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final cat = displayCategories(category);
    final shownTitle = title.trim().isEmpty ? 'Your title appears here' : title;
    final meta = [
      DateFormat(
        t.isNotebook ? 'MMM d, yyyy' : 'MMMM dd, yyyy',
      ).format(DateTime.now()),
      '${readMinutes(content)} min read',
    ].join(t.isNotebook ? ' · ' : '  ·  ');

    if (t.isNotebook) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cat != null && cat.isNotEmpty) ...[
            Text(cat.toUpperCase(), style: t.eyebrow),
            const SizedBox(height: 10),
          ],
          Text(
            shownTitle,
            style: t.display.copyWith(
              fontSize: wide ? 40 : 30,
              height: 1.1,
              letterSpacing: -0.02 * (wide ? 40 : 30),
              color: title.trim().isEmpty ? t.muted : t.ink,
            ),
          ),
          if (subtitle.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: t.body.copyWith(
                fontSize: wide ? 20 : 17,
                height: 1.5,
                color: t.muted,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border.symmetric(
                horizontal: BorderSide(color: t.hairline),
              ),
            ),
            child: Text(meta, style: t.caption),
          ),
          const SizedBox(height: 26),
          NotebookArticle(content: content, imageUrls: imageUrls),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cat != null && cat.isNotEmpty) ...[
          BugleEyebrow(cat.toUpperCase()),
          const SizedBox(height: 12),
        ],
        Text(
          shownTitle,
          style: t.display.copyWith(
            fontSize: wide ? 54 : 38,
            height: 0.98,
            color: title.trim().isEmpty ? t.muted : t.ink,
          ),
        ),
        if (subtitle.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            subtitle,
            style: t.bodyLarge.copyWith(
              fontStyle: FontStyle.italic,
              fontSize: wide ? 20 : 18,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: t.ink, width: 4),
              bottom: BorderSide(color: t.ink),
            ),
          ),
          child: Text(
            meta.toUpperCase(),
            style: t.caption.copyWith(letterSpacing: 1.2),
          ),
        ),
        const SizedBox(height: 16),
        BugleArticle(content: content, imageUrls: imageUrls),
      ],
    );
  }
}
