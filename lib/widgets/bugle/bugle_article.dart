import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/app_theme.dart';
import '../../utils/reading_size.dart';
import '../../utils/story_blocks.dart';
import '../full_image.dart';
import '../reading_overlay.dart';
import '../gallery/photo_viewer.dart';
import '../notebook/motion.dart';
import 'bugle_eyebrow.dart';

/// The Bugle reading layout: a newspaper article. Text runs in two columns on
/// wide screens, a lead photo sits under the byline, and extra photos form a
/// numbered "photo spread" between the columns. When the author places
/// photos with `[photo N]` lines, they appear there instead: full width,
/// set beside a paragraph, or as the spread (`[photos]`). Photo 1 still leads
/// at the top unless the author placed it.
class BugleArticle extends StatelessWidget {
  const BugleArticle({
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
    if (imageUrls.isNotEmpty && hasPhotoMarkers(content)) {
      return _placed(context);
    }
    final blocks = parseStoryBlocks(content);
    final keys = Map<StoryBlock, GlobalKey>.identity();
    var headings = 0;
    for (final b in blocks) {
      if (b.type == StoryBlockType.heading) {
        final k = outline?.keyAt(headings++);
        if (k != null) keys[b] = k;
      }
    }
    final twoColumns = MediaQuery.sizeOf(context).width >= 900;
    final hasSpread = imageUrls.length > 1;
    final slot = hasSpread
        ? photoSlot(blocks, imageUrls.length)
        : blocks.length;
    final endBlock = _lastParagraph(blocks);
    final before = blocks.take(slot).toList();
    final after = blocks.skip(slot).toList();

    return ValueListenableBuilder<double>(
      valueListenable: ReadingSize.scale,
      builder: (context, _, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (imageUrls.isNotEmpty) _LeadPhoto(urls: imageUrls),
          _Columns(
            blocks: before,
            twoColumns: twoColumns,
            leadIn: true,
            keys: keys,
            endBlock: endBlock,
          ),
          if (hasSpread)
            _Spread(
              urls: imageUrls,
              photos: [for (var i = 1; i < imageUrls.length; i++) i],
            ),
          _Columns(
            blocks: after,
            twoColumns: twoColumns,
            leadIn: false,
            keys: keys,
            endBlock: endBlock,
          ),
        ],
      ),
    );
  }

  /// The layout when the author placed photos by hand.
  Widget _placed(BuildContext context) {
    final lead = !placedPhotos(content).contains(0);
    final pieces = planStory(
      content,
      imageUrls.length,
      skip: lead ? const {0} : const {},
    );
    final twoColumns = MediaQuery.sizeOf(context).width >= 900;
    final endBlock = _lastParagraph([
      for (final p in pieces)
        if (p.block case final b?) b,
    ]);
    final keys = Map<StoryBlock, GlobalKey>.identity();
    var headings = 0;
    for (final p in pieces) {
      final b = p.block;
      if (p.kind == PieceKind.text && b?.type == StoryBlockType.heading) {
        final k = outline?.keyAt(headings++);
        if (k != null) keys[b!] = k;
      }
    }

    return ValueListenableBuilder<double>(
      valueListenable: ReadingSize.scale,
      builder: (context, _, _) {
        final children = <Widget>[if (lead) _LeadPhoto(urls: imageUrls)];
        final run = <StoryBlock>[];
        var firstRun = true;
        void flush() {
          if (run.isEmpty) return;
          children.add(
            _Columns(
              blocks: List.of(run),
              twoColumns: twoColumns,
              leadIn: firstRun,
              keys: keys,
              endBlock: endBlock,
            ),
          );
          firstRun = false;
          run.clear();
        }

        for (final p in pieces) {
          switch (p.kind) {
            case PieceKind.text:
              run.add(p.block!);
            case PieceKind.wide:
              flush();
              children.add(_WidePhoto(urls: imageUrls, index: p.photos.single));
            case PieceKind.side:
              flush();
              children.add(
                _SidePhoto(
                  urls: imageUrls,
                  index: p.photos.single,
                  text: _BugleBlock(
                    p.block!,
                    leadIn: firstRun,
                    endMark: identical(p.block, endBlock),
                  ),
                ),
              );
              firstRun = false;
            case PieceKind.mosaic:
              flush();
              children.add(_Spread(urls: imageUrls, photos: p.photos));
          }
        }
        flush();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      },
    );
  }
}

StoryBlock? _lastParagraph(List<StoryBlock> blocks) {
  for (final b in blocks.reversed) {
    if (b.type == StoryBlockType.paragraph) return b;
  }
  return null;
}

TextStyle _body(BuildContext context) => GoogleFonts.sourceSerif4(
  fontSize: 18 * ReadingSize.scale.value,
  height: 1.7,
  color: context.t.ink,
);

/// Story text. Paragraphs run in two balanced columns on wide screens;
/// a heading or a quote ends the run and spans the page, so each section
/// starts fresh and pull quotes sit across both columns.
class _Columns extends StatelessWidget {
  const _Columns({
    required this.blocks,
    required this.twoColumns,
    required this.leadIn,
    required this.keys,
    this.endBlock,
  });

  final List<StoryBlock> blocks;
  final bool twoColumns;
  final bool leadIn;
  final Map<StoryBlock, GlobalKey> keys;

  /// The story's last paragraph, which gets the end mark.
  final StoryBlock? endBlock;

  // Letters, plus the gap and ragged last line every paragraph adds.
  int _weight(StoryBlock b) => b.text.length + 70;

  Widget _block(StoryBlock b, {bool lead = false}) => _BugleBlock(
    b,
    key: keys[b],
    leadIn: lead,
    endMark: identical(b, endBlock),
  );

  Widget _run(BuildContext context, List<StoryBlock> run, bool lead) {
    final t = context.t;
    Widget column(List<StoryBlock> items, {required bool first}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++)
          _block(items[i], lead: lead && first && i == 0),
      ],
    );

    if (!twoColumns) return column(run, first: true);
    if (run.length < 2) {
      // One paragraph can't split; keep it at a readable column width.
      return Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: column(run, first: true),
        ),
      );
    }

    // Balance the two columns by how much text each holds.
    final total = run.fold<int>(0, (s, b) => s + _weight(b));
    var running = 0;
    var split = 1;
    var best = total;
    for (var i = 0; i < run.length - 1; i++) {
      running += _weight(run[i]);
      final diff = (total - 2 * running).abs();
      if (diff < best) {
        best = diff;
        split = i + 1;
      }
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: column(run.sublist(0, split), first: true)),
          Container(
            width: 1,
            margin: const EdgeInsets.symmetric(horizontal: 18),
            color: t.ink,
          ),
          Expanded(child: column(run.sublist(split), first: false)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (blocks.isEmpty) return const SizedBox.shrink();
    final children = <Widget>[];
    final run = <StoryBlock>[];
    var leadUsed = !leadIn;
    void flush() {
      if (run.isEmpty) return;
      children.add(_run(context, List.of(run), !leadUsed));
      leadUsed = true;
      run.clear();
    }

    for (final b in blocks) {
      if (b.type == StoryBlockType.paragraph) {
        run.add(b);
      } else {
        flush();
        children.add(_block(b));
      }
    }
    flush();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _BugleBlock extends StatelessWidget {
  const _BugleBlock(
    this.block, {
    required this.leadIn,
    this.endMark = false,
    super.key,
  });

  final StoryBlock block;
  final bool leadIn;

  /// Ends the paragraph with a small black square, as newspapers do.
  final bool endMark;

  @override
  Widget build(BuildContext context) => ScrollReveal(child: _content(context));

  Widget _content(BuildContext context) {
    final t = context.t;
    switch (block.type) {
      case StoryBlockType.heading:
        // Each section starts under a heavy rule, across the whole page.
        return Container(
          margin: const EdgeInsets.only(top: 18, bottom: 10),
          padding: const EdgeInsets.only(top: 10),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: t.ink, width: 3)),
          ),
          child: Semantics(
            header: true,
            child: SelectableText(
              block.text.toUpperCase(),
              style: t.display.copyWith(
                fontSize: 30,
                height: 1.05,
                color: t.accent,
              ),
            ),
          ),
        );
      case StoryBlockType.quote:
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 16),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            border: Border.symmetric(
              horizontal: BorderSide(color: t.ink, width: 2),
            ),
          ),
          child: SelectableText(
            block.text.toUpperCase(),
            textAlign: TextAlign.center,
            style: t.display.copyWith(
              fontSize: 34,
              height: 1.05,
              color: t.accent,
            ),
          ),
        );
      case StoryBlockType.paragraph:
        final style = _body(context);
        final spans = <InlineSpan>[];
        if (leadIn) {
          // First few words in the headline face, like a newspaper lead-in.
          final words = block.text.split(' ');
          final n = words.length < 5 ? words.length : 3;
          final head = words.take(n).join(' ');
          final rest = words.length > n ? ' ${words.skip(n).join(' ')}' : '';
          spans.add(
            TextSpan(
              text: head.toUpperCase(),
              style: t.display.copyWith(
                fontSize: 22,
                color: t.accent,
                letterSpacing: 0.5,
              ),
            ),
          );
          spans.add(TextSpan(text: rest));
        } else {
          spans.add(TextSpan(text: block.text));
        }
        if (endMark) {
          spans.add(
            TextSpan(
              text: ' \u25A0',
              style: TextStyle(color: t.ink, fontWeight: FontWeight.w700),
              semanticsLabel: '',
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: SelectableText.rich(TextSpan(children: spans), style: style),
        );
    }
  }
}

class _LeadPhoto extends StatelessWidget {
  const _LeadPhoto({required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18, right: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            label: 'Open photo 1 of ${urls.length}',
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () =>
                    showPhotoViewer(context, urls: urls, initialIndex: 0),
                child: Container(
                  height: wide ? 460 : 300,
                  decoration: BoxDecoration(
                    border: Border.all(color: t.ink, width: 2),
                    boxShadow: [
                      BoxShadow(color: t.ink, offset: const Offset(4, 4)),
                    ],
                  ),
                  child: ExcludeSemantics(
                    child: FullImage(
                      url: urls.first,
                      background: t.night ? t.surface : Colors.grey.shade200,
                      onError: () => Center(
                        child: Icon(Icons.broken_image_outlined, color: t.ink),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.only(top: 5),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.ink)),
            ),
            child: Text(
              'PHOTO 1. TAP TO ENLARGE.',
              style: t.caption.copyWith(letterSpacing: 1.2),
            ),
          ),
        ],
      ),
    );
  }
}

/// Photos after the first: numbered figures with hard shadows, up to three,
/// with a "+N" on the last when there are more.
class _Spread extends StatelessWidget {
  const _Spread({required this.urls, required this.photos});

  final List<String> urls;

  /// Which photos (0-based) to show, in order.
  final List<int> photos;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final shown = photos.length > 3 ? 3 : photos.length;
    final more = photos.length - shown;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 14),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: t.ink, width: 4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BugleEyebrow('THE PHOTO SPREAD'),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 4, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < shown; i++) ...[
                  if (i > 0) SizedBox(width: narrow ? 8 : 16),
                  Expanded(
                    child: _Figure(
                      urls: urls,
                      index: photos[i],
                      more: i == shown - 1 ? more : 0,
                    ),
                  ),
                ],
                // A lone extra photo would stretch too wide; keep it modest.
                if (shown == 1) const Spacer(flex: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.urls, required this.index, required this.more});

  final List<String> urls;
  final int index;
  final int more;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Semantics(
      button: true,
      label: more > 0
          ? 'Open photo viewer, $more more photos'
          : 'Open photo ${index + 1} of ${urls.length}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () =>
              showPhotoViewer(context, urls: urls, initialIndex: index),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: t.ink, width: 2),
                    boxShadow: [
                      BoxShadow(color: t.ink, offset: const Offset(3, 3)),
                    ],
                  ),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        FullImage(
                          url: urls[index],
                          background: t.night
                              ? t.surface
                              : Colors.grey.shade200,
                        ),
                        if (more > 0)
                          ColoredBox(
                            color: Colors.black.withValues(alpha: 0.55),
                            child: Center(
                              child: Text(
                                '+$more',
                                style: t.display.copyWith(
                                  fontSize: 34,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'FIG. ${index + 1}',
                  style: t.caption.copyWith(letterSpacing: 1.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hard-shadowed newspaper frame around a photo, with its caption bar.
Widget _framed(
  BuildContext context, {
  required List<String> urls,
  required int index,
  required double height,
  required String caption,
}) {
  final t = context.t;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        button: true,
        label: 'Open photo ${index + 1} of ${urls.length}',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () =>
                showPhotoViewer(context, urls: urls, initialIndex: index),
            child: Container(
              height: height,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                border: Border.all(color: t.ink, width: 2),
                boxShadow: [
                  BoxShadow(color: t.ink, offset: const Offset(4, 4)),
                ],
              ),
              child: ExcludeSemantics(
                child: FullImage(
                  url: urls[index],
                  background: t.night ? t.surface : Colors.grey.shade200,
                  onError: () => Center(
                    child: Icon(Icons.broken_image_outlined, color: t.ink),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.only(top: 5),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: t.ink)),
        ),
        child: Text(caption, style: t.caption.copyWith(letterSpacing: 1.2)),
      ),
    ],
  );
}

/// `[photo N]`: a photo across the full page, between runs of text.
class _WidePhoto extends StatelessWidget {
  const _WidePhoto({required this.urls, required this.index});

  final List<String> urls;
  final int index;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: ScrollReveal(
        child: _framed(
          context,
          urls: urls,
          index: index,
          height: wide ? 440 : 280,
          caption: 'PHOTO ${index + 1}. TAP TO ENLARGE.',
        ),
      ),
    );
  }
}

/// `[photo N side]`: a column photo set beside its paragraph. On narrow
/// screens it sits under the paragraph instead.
class _SidePhoto extends StatelessWidget {
  const _SidePhoto({
    required this.urls,
    required this.index,
    required this.text,
  });

  final List<String> urls;
  final int index;
  final Widget text;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final photo = ScrollReveal(
          child: _framed(
            context,
            urls: urls,
            index: index,
            height: constraints.maxWidth < 560 ? 240 : 260,
            caption: 'PHOTO ${index + 1}.',
          ),
        );
        if (constraints.maxWidth < 560) {
          return Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [text, const SizedBox(height: 4), photo],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: text),
              const SizedBox(width: 20),
              SizedBox(width: constraints.maxWidth * 0.38, child: photo),
            ],
          ),
        );
      },
    );
  }
}
