import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/app_theme.dart';
import '../../utils/reading_size.dart';
import '../../utils/story_blocks.dart';
import '../full_image.dart';
import '../story_image.dart';
import '../reading_overlay.dart';
import '../gallery/photo_viewer.dart';
import 'motion.dart';
import 'rl_mark.dart';

/// Widest the reading text grows. Wide photos and mosaics may use the full
/// width the article is given, so they break out past the text.
const double kStoryTextWidth = 700;

/// The RL Notes reading column: a journal entry in a narrow serif column.
/// Sub-headings and quotes come from `##` and `>` lines. Photos are laid out
/// by [planStory]: wide between paragraphs, beside a paragraph, or as a
/// mosaic, either automatically or where `[photo N]` markers put them.
class NotebookArticle extends StatelessWidget {
  const NotebookArticle({
    required this.content,
    required this.imageUrls,
    this.outline,
    super.key,
  });

  final String content;
  final List<String> imageUrls;
  final StoryOutline? outline;

  @override
  Widget build(BuildContext context) {
    final pieces = planStory(content, imageUrls.length);
    var headings = 0;
    final firstParagraph = pieces.indexWhere(
      (p) => p.block?.type == StoryBlockType.paragraph,
    );

    Widget column(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kStoryTextWidth),
        // Full column width, so short lines stay left-aligned.
        child: SizedBox(width: double.infinity, child: child),
      ),
    );

    Widget piece(int i) {
      final p = pieces[i];
      switch (p.kind) {
        case PieceKind.text:
          final block = p.block!;
          return column(
            _Block(
              block,
              dropCap: i == firstParagraph,
              key: block.type == StoryBlockType.heading
                  ? outline?.keyAt(headings++)
                  : null,
            ),
          );
        case PieceKind.wide:
          return _WidePhoto(urls: imageUrls, index: p.photos.single);
        case PieceKind.side:
          return column(
            _BesidePhoto(
              urls: imageUrls,
              index: p.photos.single,
              text: _Block(p.block!, dropCap: i == firstParagraph),
            ),
          );
        case PieceKind.mosaic:
          return _Mosaic(urls: imageUrls, photos: p.photos);
      }
    }

    return ValueListenableBuilder<double>(
      valueListenable: ReadingSize.scale,
      builder: (context, _, _) {
        headings = 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < pieces.length; i++) piece(i),
            const SizedBox(height: 24),
            const Center(child: RlMark(size: 30)),
          ],
        );
      },
    );
  }
}

TextStyle _serif(BuildContext context, {double? size, FontStyle? style}) {
  final wide = MediaQuery.sizeOf(context).width >= 700;
  return GoogleFonts.sourceSerif4(
    fontSize: (size ?? (wide ? 19 : 18)) * ReadingSize.scale.value,
    height: 1.8,
    fontStyle: style,
    color: context.t.night ? context.t.ink : const Color(0xFF26272C),
  );
}

class _Block extends StatelessWidget {
  const _Block(this.block, {this.dropCap = false, super.key});

  final StoryBlock block;
  final bool dropCap;

  @override
  Widget build(BuildContext context) => ScrollReveal(child: _content(context));

  Widget _content(BuildContext context) {
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    switch (block.type) {
      case StoryBlockType.heading:
        return Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 10),
          child: Semantics(
            header: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 18,
                  height: 3,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: t.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Flexible(
                  child: SelectableText(
                    block.text,
                    style: t.headline.copyWith(fontSize: wide ? 26 : 22),
                  ),
                ),
              ],
            ),
          ),
        );
      case StoryBlockType.quote:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Container(
            padding: const EdgeInsets.only(left: 18),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: t.accent, width: 3)),
            ),
            child: SelectableText(
              block.text,
              style: _serif(
                context,
                size: wide ? 22 : 20,
                style: FontStyle.italic,
              ).copyWith(height: 1.5, color: t.ink),
            ),
          ),
        );
      case StoryBlockType.paragraph:
        return Padding(
          padding: EdgeInsets.only(bottom: wide ? 24 : 20),
          child: dropCap && block.text.length > 60
              ? SelectableText.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: block.text.substring(0, 1),
                        style: t.display.copyWith(
                          fontSize: (wide ? 40 : 36) * ReadingSize.scale.value,
                          color: t.accent,
                          height: 1,
                        ),
                      ),
                      TextSpan(text: block.text.substring(1)),
                    ],
                  ),
                  style: _serif(context),
                )
              : SelectableText(block.text, style: _serif(context)),
        );
    }
  }
}

/// Opens the full-size viewer on [index] of the story's photos.
Widget _tappable(
  BuildContext context, {
  required List<String> urls,
  required int index,
  required String label,
  required Widget child,
}) {
  return Semantics(
    button: true,
    label: label,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => showPhotoViewer(context, urls: urls, initialIndex: index),
        child: ExcludeSemantics(child: child),
      ),
    ),
  );
}

Widget _caption(BuildContext context, String text, {TextAlign? align}) =>
    Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(text, textAlign: align, style: context.t.caption),
    );

Widget _broken(BuildContext context) => SizedBox(
  height: 160,
  child: Center(
    child: Icon(Icons.broken_image_outlined, color: context.t.muted),
  ),
);

/// A: one photo between paragraphs, wider than the text. Shown whole; a
/// soft panel fills the sides of tall photos.
class _WidePhoto extends StatelessWidget {
  const _WidePhoto({required this.urls, required this.index});

  final List<String> urls;
  final int index;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return Padding(
      padding: EdgeInsets.only(top: 8, bottom: wide ? 36 : 28),
      child: ScrollReveal(
        child: Column(
          children: [
            _tappable(
              context,
              urls: urls,
              index: index,
              label: 'Open photo ${index + 1} of ${urls.length}',
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: t.night ? t.surface : t.accentSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: wide ? 560 : 420),
                    child: storyImage(
                      urls[index],
                      fit: BoxFit.contain,
                      frameBuilder: (context, child, frame, sync) =>
                          frame == null && !sync
                          ? const SizedBox(height: 320, width: double.infinity)
                          : child,
                      errorBuilder: (_, _, _) => _broken(context),
                    ),
                  ),
                ),
              ),
            ),
            _caption(context, 'Photo ${index + 1} · tap to enlarge'),
          ],
        ),
      ),
    );
  }
}

/// D: a photo next to the paragraph it belongs to. On narrow screens it
/// drops below the paragraph instead.
class _BesidePhoto extends StatelessWidget {
  const _BesidePhoto({
    required this.urls,
    required this.index,
    required this.text,
  });

  final List<String> urls;
  final int index;
  final Widget text;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    Widget photo(double maxHeight) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tappable(
          context,
          urls: urls,
          index: index,
          label: 'Open photo ${index + 1} of ${urls.length}',
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: t.night ? t.surface : t.accentSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: storyImage(
                  urls[index],
                  fit: BoxFit.contain,
                  frameBuilder: (context, child, frame, sync) =>
                      frame == null && !sync
                      ? const SizedBox(height: 220, width: double.infinity)
                      : child,
                  errorBuilder: (_, _, _) => _broken(context),
                ),
              ),
            ),
          ),
        ),
        _caption(context, 'Photo ${index + 1}'),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              text,
              Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: ScrollReveal(child: photo(380)),
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: text),
            const SizedBox(width: 28),
            SizedBox(
              width: constraints.maxWidth * 0.4,
              child: Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 24),
                child: ScrollReveal(child: photo(420)),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// B: several photos as one block: two side by side, or one large and two
/// small, with "+N" on the last tile when there are more.
class _Mosaic extends StatelessWidget {
  const _Mosaic({required this.urls, required this.photos});

  final List<String> urls;
  final List<int> photos;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final gap = narrow ? 6.0 : 8.0;
    final shown = photos.length > 3 ? 3 : photos.length;
    final more = photos.length - shown;

    Widget tile(int slot) {
      final index = photos[slot];
      final last = slot == shown - 1 && more > 0;
      return _tappable(
        context,
        urls: urls,
        index: index,
        label: last
            ? 'Open photo viewer, $more more photos'
            : 'Open photo ${index + 1} of ${urls.length}',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              FullImage(
                url: urls[index],
                background: t.night ? t.surface : t.accentSoft,
              ),
              if (last)
                ColoredBox(
                  color: Colors.black.withValues(alpha: 0.5),
                  child: Center(
                    child: Text(
                      '+$more',
                      style: t.headline.copyWith(
                        fontSize: narrow ? 24 : 30,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    final Widget grid = shown == 2
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: tile(0)),
              SizedBox(width: gap),
              Expanded(child: tile(1)),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 2, child: tile(0)),
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: tile(1)),
                    SizedBox(height: gap),
                    Expanded(child: tile(2)),
                  ],
                ),
              ),
            ],
          );

    return Padding(
      padding: EdgeInsets.only(top: 8, bottom: narrow ? 28 : 36),
      child: ScrollReveal(
        child: Column(
          children: [
            AspectRatio(aspectRatio: narrow ? 4 / 3 : 16 / 9, child: grid),
            _caption(context, '${photos.length} photos · tap any to view'),
          ],
        ),
      ),
    );
  }
}
