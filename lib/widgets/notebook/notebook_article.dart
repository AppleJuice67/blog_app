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

/// The RL Notes reading column: a journal entry in a narrow serif column.
/// Sub-headings and quotes come from `##` and `>` lines. Photos are placed by
/// [photoSlot]: one photo sits inside the text, several form a taped polaroid
/// row, so they never push the reading down.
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
    final blocks = parseStoryBlocks(content);
    var headings = 0;
    final slot = photoSlot(blocks, imageUrls.length);

    Widget photos() => imageUrls.length == 1
        ? _Figure(url: imageUrls.first, urls: imageUrls)
        : _PolaroidRow(urls: imageUrls);

    final firstParagraph = blocks.indexWhere(
      (b) => b.type == StoryBlockType.paragraph,
    );

    return ValueListenableBuilder<double>(
      valueListenable: ReadingSize.scale,
      builder: (context, _, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            _Block(
              blocks[i],
              dropCap: i == firstParagraph,
              key: blocks[i].type == StoryBlockType.heading
                  ? outline?.keyAt(headings++)
                  : null,
            ),
            if (imageUrls.isNotEmpty && i + 1 == slot) photos(),
          ],
          if (imageUrls.isNotEmpty && blocks.isEmpty) photos(),
          const SizedBox(height: 24),
          const Center(child: RlMark(size: 30)),
        ],
      ),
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

TextStyle _hand(BuildContext context, {double size = 19}) => GoogleFonts.caveat(
  fontSize: size,
  fontWeight: FontWeight.w600,
  color: context.t.muted,
);

/// One photo inside the text: shown in full on a soft tinted panel.
class _Figure extends StatelessWidget {
  const _Figure({required this.url, required this.urls});

  final String url;
  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 28),
      child: Column(
        children: [
          Semantics(
            button: true,
            label: 'Open photo',
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () =>
                    showPhotoViewer(context, urls: urls, initialIndex: 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: t.accentSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 480),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: ExcludeSemantics(
                          child: storyImage(
                            url,
                            fit: BoxFit.contain,
                            frameBuilder: (context, child, frame, sync) =>
                                frame == null && !sync
                                ? const SizedBox(height: 260, width: 200)
                                : child,
                            errorBuilder: (_, _, _) => SizedBox(
                              height: 160,
                              child: Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: t.muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text('Photo 1 · tap to view full size', style: _hand(context)),
        ],
      ),
    );
  }
}

/// Several photos: up to three taped polaroids; a "+N" on the last one when
/// there are more. Tapping any opens the full-size viewer.
class _PolaroidRow extends StatelessWidget {
  const _PolaroidRow({required this.urls});

  final List<String> urls;

  static const _tilt = [-0.026, 0.02, -0.011];

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final shown = urls.length > 3 ? 3 : urls.length;
    final extra = urls.length - shown;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < shown; i++) ...[
            if (i > 0) SizedBox(width: narrow ? 8 : 16),
            Expanded(
              child: Transform.rotate(
                angle: _tilt[i],
                child: Semantics(
                  button: true,
                  label: i == shown - 1 && extra > 0
                      ? 'Open photo viewer, $extra more photos'
                      : 'Open photo ${i + 1} of ${urls.length}',
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () =>
                          showPhotoViewer(context, urls: urls, initialIndex: i),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            padding: EdgeInsets.fromLTRB(
                              narrow ? 5 : 8,
                              narrow ? 5 : 8,
                              narrow ? 5 : 8,
                              2,
                            ),
                            decoration: BoxDecoration(
                              color: t.night ? t.surface : Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: t.hairline),
                              boxShadow: t.cardShadow,
                            ),
                            child: ExcludeSemantics(
                              child: Column(
                                children: [
                                  AspectRatio(
                                    aspectRatio: 1,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(3),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          FullImage(
                                            url: urls[i],
                                            background: t.accentSoft,
                                          ),
                                          if (i == shown - 1 && extra > 0)
                                            ColoredBox(
                                              color: Colors.black.withValues(
                                                alpha: 0.55,
                                              ),
                                              child: Center(
                                                child: Text(
                                                  '+$extra',
                                                  style: t.headline.copyWith(
                                                    fontSize: 28,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      'Photo ${i + 1}',
                                      style: _hand(
                                        context,
                                        size: narrow ? 15 : 18,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: -8,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Transform.rotate(
                                angle: -0.05,
                                child: Container(
                                  width: 44,
                                  height: 14,
                                  color: const Color(
                                    0xFFF5D44A,
                                  ).withValues(alpha: 0.75),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
