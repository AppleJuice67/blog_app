import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../theme/app_theme.dart';
import '../../utils/categories.dart';
import '../../utils/read_time.dart';
import '../../utils/server_time.dart';
import '../owner_actions.dart';
import '../full_image.dart';
import '../read_badge.dart';
import 'motion.dart';

/// Tells a card's contents whether the pointer is over the card.
class CardHover extends InheritedWidget {
  const CardHover({required this.hovering, required super.child, super.key});

  final bool hovering;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CardHover>()?.hovering ??
      false;

  @override
  bool updateShouldNotify(CardHover old) => old.hovering != hovering;
}

/// Opens a story, handing the feed row to the details screen so it can paint
/// immediately while the full story loads.
void openStory(BuildContext context, Map<String, dynamic> post) {
  context.push('/post/${post['id']}', extra: Map<String, dynamic>.from(post));
}

String _meta(Map<String, dynamic> post) {
  final created = post['created_at'] as String?;
  final date = created == null
      ? null
      : DateFormat('MMM d, yyyy').format(parseServerTime(created));
  final minutes = readMinutes((post['content'] as String?) ?? '');
  return [?date, '$minutes min read'].join(' · ');
}

/// Cover picture, or a soft gradient when the story has none.
class NotebookCover extends StatelessWidget {
  const NotebookCover({
    required this.imageUrl,
    required this.seed,
    required this.radius,
    this.height,
    this.aspectRatio,
    this.postId,
    super.key,
  });

  /// When set, a "Read" mark shows on stories this visitor has opened.
  final int? postId;

  final String? imageUrl;
  final int seed;
  final double radius;
  final double? height;
  final double? aspectRatio;

  static const _hues = [228.0, 24.0, 160.0, 330.0, 45.0, 280.0];

  @override
  Widget build(BuildContext context) {
    final hue = _hues[seed.abs() % _hues.length];
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSLColor.fromAHSL(1, hue, 0.42, 0.84).toColor(),
            HSLColor.fromAHSL(1, hue + 8, 0.38, 0.70).toColor(),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.photo_outlined,
          size: 28,
          color: HSLColor.fromAHSL(1, hue, 0.30, 0.30).toColor(),
        ),
      ),
    );

    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    // The gradient sits underneath, so there is never an empty box while the
    // picture loads or if it fails.
    Widget child = hasImage
        ? Stack(
            fit: StackFit.expand,
            children: [
              placeholder,
              FullImage(url: imageUrl!, background: Colors.transparent),
            ],
          )
        : placeholder;

    final zoom =
        CardHover.of(context) && !MediaQuery.disableAnimationsOf(context);
    child = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: AnimatedScale(
        scale: zoom ? 1.06 : 1,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
        child: child,
      ),
    );
    if (postId != null) {
      child = Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned(top: 12, left: 12, child: ReadBadge(postId: postId!)),
        ],
      );
    }
    if (aspectRatio != null) {
      return AspectRatio(aspectRatio: aspectRatio!, child: child);
    }
    return SizedBox(height: height, width: double.infinity, child: child);
  }
}

/// Wraps a card in the Notebook surface: hairline border, soft shadow, and a
/// 2px lift on hover (skipped when the system asks for reduced motion).
class _CardShell extends StatefulWidget {
  const _CardShell({
    required this.radius,
    required this.semanticLabel,
    required this.onTap,
    required this.child,
  });

  final double radius;
  final String semanticLabel;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_CardShell> createState() => _CardShellState();
}

class _CardShellState extends State<_CardShell> {
  bool _hover = false;
  Offset _tilt = Offset.zero; // -0.5..0.5 across the card

  void _track(PointerEvent e) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    setState(() {
      _tilt = Offset(
        (e.localPosition.dx / box.size.width - 0.5).clamp(-0.5, 0.5),
        (e.localPosition.dy / box.size.height - 0.5).clamp(-0.5, 0.5),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final lift = _hover && !reduce ? -4.0 : 0.0;
    final tilt = _hover && !reduce ? _tilt : Offset.zero;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onHover: _track,
      onExit: (_) => setState(() {
        _hover = false;
        _tilt = Offset.zero;
      }),
      child: PressScale(
        scale: 0.985,
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          transformAlignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0008)
            ..translateByDouble(0, lift, 0, 1)
            ..rotateX(-tilt.dy * 0.12)
            ..rotateY(tilt.dx * 0.12),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(color: t.hairline),
            boxShadow: t.cardShadow,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(widget.radius),
            clipBehavior: Clip.antiAlias,
            child: Semantics(
              button: true,
              label: widget.semanticLabel,
              child: InkWell(
                onTap: widget.onTap,
                child: CardHover(hovering: _hover, child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Read →" that slides in while the pointer is over the card.
class _ReadPrompt extends StatelessWidget {
  const _ReadPrompt();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final on = CardHover.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: AnimatedSlide(
        duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
        offset: on ? Offset.zero : const Offset(-0.3, 0),
        child: AnimatedOpacity(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
          opacity: on ? 1 : 0,
          child: Text(
            'Read →',
            style: t.caption.copyWith(
              color: t.accent,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _OwnerRow extends StatelessWidget {
  const _OwnerRow({required this.post, required this.onRefresh});

  final Map<String, dynamic> post;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return OwnerActions(
      id: post['id'] as int,
      title: (post['title'] as String?) ?? '',
      subtitle: (post['subtitle'] as String?) ?? '',
      content: (post['content'] as String?) ?? '',
      imageUrl: post['image_url'] as String?,
      category: post['category'] as String?,
      allowReactions: (post['allow_reactions'] as bool?) ?? true,
      onRefresh: onRefresh,
    );
  }
}

String? _category(Map<String, dynamic> post) {
  return displayCategories(post['category'] as String?);
}

/// One story in the 3-column grid.
class NotebookStoryCard extends StatelessWidget {
  const NotebookStoryCard({
    required this.post,
    required this.onRefresh,
    super.key,
  });

  final Map<String, dynamic> post;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final category = _category(post);
    final title = (post['title'] as String?) ?? '';
    final subtitle = (post['subtitle'] as String?) ?? '';

    return _CardShell(
      radius: t.radiusCard,
      semanticLabel: 'Read story: $title',
      onTap: () => openStory(context, post),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
            child: NotebookCover(
              imageUrl: post['image_url'] as String?,
              seed: post['id'] as int,
              postId: post['id'] as int,
              radius: 12,
              height: narrow ? 180 : 200,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (category != null) ...[
                  Text(category.toUpperCase(), style: t.eyebrow),
                  const SizedBox(height: 8),
                ],
                Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: t.headline.copyWith(
                    fontSize: narrow ? 22 : 24,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.01 * 24,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: t.body.copyWith(fontSize: 15, color: t.muted),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: Text(_meta(post), style: t.caption)),
                    const _ReadPrompt(),
                  ],
                ),
                _OwnerRow(post: post, onRefresh: onRefresh),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The large story at the top of the first page.
class NotebookFeaturedCard extends StatelessWidget {
  const NotebookFeaturedCard({
    required this.post,
    required this.onRefresh,
    super.key,
  });

  final Map<String, dynamic> post;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final category = _category(post);
    final title = (post['title'] as String?) ?? '';
    final subtitle = (post['subtitle'] as String?) ?? '';

    final cover = NotebookCover(
      imageUrl: post['image_url'] as String?,
      seed: post['id'] as int,
      postId: post['id'] as int,
      radius: 16,
      aspectRatio: wide ? null : 16 / 10,
      height: wide ? 380 : null,
    );

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: t.accentSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                (post['is_pinned'] == true ? 'Pinned' : t.copy.featuredLabel)
                    .toUpperCase(),
                style: t.eyebrow.copyWith(letterSpacing: 0.06 * 12),
              ),
            ),
            if (category != null)
              Text(category.toUpperCase(), style: t.eyebrow),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          title,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: t.headline.copyWith(
            fontSize: wide ? 44 : 30,
            height: 1.1,
            letterSpacing: -0.02 * 44,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            subtitle,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: t.body.copyWith(fontSize: wide ? 18 : 16, color: t.muted),
          ),
        ],
        const SizedBox(height: 14),
        Text(_meta(post), style: t.caption),
        const SizedBox(height: 18),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t.copy.storyCta, style: t.button.copyWith(color: t.link)),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward, size: 16, color: t.link),
          ],
        ),
        _OwnerRow(post: post, onRefresh: onRefresh),
      ],
    );

    return _CardShell(
      radius: t.radiusFeatured,
      semanticLabel: 'Read story: $title',
      onTap: () => openStory(context, post),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  flex: 115,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: cover,
                  ),
                ),
                Expanded(
                  flex: 100,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 44,
                      vertical: 40,
                    ),
                    child: text,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(padding: const EdgeInsets.all(10), child: cover),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 26),
                  child: text,
                ),
              ],
            ),
    );
  }
}
