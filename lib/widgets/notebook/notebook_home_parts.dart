import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_theme.dart';
import '../typed_text.dart';
import 'doodle_stickers.dart';
import 'motion.dart';
import 'notebook_story_card.dart';

double notebookMargin(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 700 ? 64 : 20;

/// Eyebrow, big headline and one line of introduction, with doodle stickers
/// beside it on wide screens and below it on narrow ones.
class NotebookHero extends StatelessWidget {
  const NotebookHero({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 700;
    final beside = width >= 960;
    final size = beside ? 58.0 : (wide ? 68.0 : 38.0);

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FadeUp(
          child: Text(
            t.copy.heroKicker.toUpperCase(),
            style: t.eyebrow.copyWith(fontSize: 13, letterSpacing: 0.1 * 13),
          ),
        ),
        const SizedBox(height: 14),
        FadeUp(
          delay: const Duration(milliseconds: 90),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Semantics(
              header: true,
              child: TypedText(
                segments: [
                  TypedSegment(t.copy.heroHeadline),
                  if (t.copy.heroAccent.isNotEmpty) ...[
                    const TypedSegment('\n'),
                    TypedSegment(t.copy.heroAccent, TextStyle(color: t.accent)),
                  ],
                ],
                caretColor: t.accent,
                onceKey: 'home-hero',
                style: t.display.copyWith(
                  fontSize: size,
                  letterSpacing: -0.025 * size,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FadeUp(
          delay: const Duration(milliseconds: 180),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Text(
              t.copy.heroBody,
              style: t.body.copyWith(
                fontSize: wide ? 20 : 17,
                height: 1.6,
                color: t.muted,
              ),
            ),
          ),
        ),
      ],
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(0, wide ? 72 : 36, 0, 8),
      child: beside
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: text),
                const SizedBox(width: 32),
                const SizedBox(
                  width: 360,
                  child: FadeUp(
                    delay: Duration(milliseconds: 260),
                    offset: 28,
                    child: DoodleStickers(),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                text,
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: width < 500 ? 170 : 220,
                    child: const FadeUp(
                      delay: Duration(milliseconds: 260),
                      offset: 28,
                      child: DoodleStickers(),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Search box and category chips.
class NotebookFilters extends StatelessWidget {
  const NotebookFilters({
    required this.controller,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.categories,
    required this.selected,
    required this.onCategory,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final List<String> categories;
  final String? selected;
  final ValueChanged<String?> onCategory;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 24, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SizedBox(
              height: 56,
              child: TextField(
                controller: controller,
                onChanged: onSearchChanged,
                textInputAction: TextInputAction.search,
                style: t.body,
                decoration: InputDecoration(
                  hintText: t.copy.searchHint,
                  hintStyle: t.body.copyWith(color: t.muted),
                  prefixIcon: Icon(Icons.search, color: t.muted, size: 20),
                  suffixIcon: controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: Icon(Icons.close, color: t.muted, size: 20),
                          onPressed: onClearSearch,
                        ),
                  filled: true,
                  fillColor: t.surface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18),
                  border: border(t.hairline),
                  enabledBorder: border(t.hairline),
                  focusedBorder: border(t.accent, 2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final category in <String?>[null, ...categories])
                _Chip(
                  label: category ?? 'All',
                  selected: selected == category,
                  onTap: () => onCategory(category),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label category',
      child: PressScale(
        child: Material(
          animationDuration: const Duration(milliseconds: 220),
          color: selected ? t.ink : t.surface,
          shape: StadiumBorder(
            side: BorderSide(color: selected ? t.ink : t.hairline),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Center(
                  widthFactor: 1,
                  child: ExcludeSemantics(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 220),
                      style: t.button.copyWith(
                        fontWeight: FontWeight.w500,
                        color: selected ? t.onAccent : t.ink,
                      ),
                      child: Text(label),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Featured story (first page, no filters) followed by a 3-column grid that
/// drops to 2 and then 1 column on narrower screens.
class NotebookStories extends StatelessWidget {
  const NotebookStories({
    required this.posts,
    required this.showFeatured,
    required this.total,
    required this.onRefresh,
    super.key,
  });

  final List<Map<String, dynamic>> posts;
  final bool showFeatured;
  final int total;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 700;
    final featured = showFeatured && posts.isNotEmpty ? posts.first : null;
    final grid = featured == null ? posts : posts.skip(1).toList();
    final columns = width >= 1000 ? 3 : (width >= 700 ? 2 : 1);
    final gap = wide ? 28.0 : 16.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (featured != null)
          Padding(
            padding: EdgeInsets.only(top: wide ? 28 : 20),
            child: FadeUp(
              delay: const Duration(milliseconds: 380),
              child: NotebookFeaturedCard(post: featured, onRefresh: onRefresh),
            ),
          ),
        if (grid.isNotEmpty) ...[
          SizedBox(height: wide ? 48 : 28),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Semantics(
                header: true,
                child: Text(
                  t.copy.sectionHeading,
                  style: t.headline.copyWith(fontSize: wide ? 30 : 24),
                ),
              ),
              TextButton(
                onPressed: () => context.push('/journal'),
                style: TextButton.styleFrom(
                  foregroundColor: t.link,
                  minimumSize: const Size(44, 44),
                ),
                child: Text(
                  wide ? 'All $total entries →' : 'All entries →',
                  style: t.caption.copyWith(
                    color: t.link,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: wide ? 24 : 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < grid.length; i++)
                    SizedBox(
                      width: cardWidth,
                      child: FadeUp(
                        delay: Duration(
                          milliseconds: 440 + (i < 6 ? i : 6) * 80,
                        ),
                        child: NotebookStoryCard(
                          post: grid[i],
                          onRefresh: onRefresh,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

/// "Previous · Page 1 of 3 · Next". Hidden by the caller when there is one page.
class NotebookPager extends StatelessWidget {
  const NotebookPager({
    required this.page,
    required this.totalPages,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final int page;
  final int totalPages;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width >= 700;

    final label = Text(
      'Page ${page + 1} of $totalPages',
      style: t.caption.copyWith(fontWeight: FontWeight.w500),
    );
    final previous = _PagerButton(
      label: 'Previous',
      icon: Icons.chevron_left,
      onTap: onPrevious,
    );
    final next = _PagerButton(
      label: 'Next',
      icon: Icons.chevron_right,
      trailingIcon: true,
      primary: true,
      onTap: onNext,
    );

    return Padding(
      padding: EdgeInsets.only(top: wide ? 56 : 32, bottom: wide ? 72 : 40),
      child: Row(
        mainAxisAlignment: wide
            ? MainAxisAlignment.center
            : MainAxisAlignment.spaceBetween,
        children: [
          previous,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: wide ? 16 : 0),
            child: label,
          ),
          next,
        ],
      ),
    );
  }
}

class _PagerButton extends StatelessWidget {
  const _PagerButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.trailingIcon = false,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool trailingIcon;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final enabled = onTap != null;
    final fg = primary ? t.onAccent : t.ink;
    final children = [
      if (!trailingIcon) Icon(icon, size: 22, color: fg),
      Text(label, style: t.button.copyWith(color: fg)),
      if (trailingIcon) Icon(icon, size: 22, color: fg),
    ];

    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: primary ? t.accent : t.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radiusButton),
          side: BorderSide(color: primary ? t.accent : t.hairline),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(t.radiusButton),
          ),
          onTap: onTap,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown when there are no stories, or when filters match none.
class NotebookEmptyState extends StatelessWidget {
  const NotebookEmptyState({
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 28),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(t.radiusCard),
          border: Border.all(color: t.fieldBorder),
        ),
        child: Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: t.headline.copyWith(fontSize: 26),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: t.body.copyWith(color: t.muted),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: t.ink,
                  backgroundColor: t.surface,
                  minimumSize: const Size(44, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  side: BorderSide(color: t.hairline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(t.radiusButton),
                  ),
                  textStyle: t.button,
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class NotebookFooter extends StatelessWidget {
  const NotebookFooter({required this.isLoggedIn, super.key});

  final bool isLoggedIn;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width >= 700;

    final links = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isLoggedIn) ...[
          InkWell(
            onTap: () => context.push('/login'),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Align(
                alignment: Alignment.center,
                widthFactor: 1,
                child: Text(
                  'Author login',
                  style: t.caption.copyWith(
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
        ],
        Text('© ${DateTime.now().year}', style: t.caption),
      ],
    );
    final brand = Text(t.copy.brand, style: t.headline.copyWith(fontSize: 18));
    final tagline = Text(t.copy.footerTagline, style: t.caption);

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.hairline)),
      ),
      padding: EdgeInsets.symmetric(vertical: wide ? 40 : 32),
      child: wide
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                brand,
                Flexible(child: tagline),
                links,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                brand,
                const SizedBox(height: 16),
                tagline,
                const SizedBox(height: 16),
                links,
              ],
            ),
    );
  }
}
