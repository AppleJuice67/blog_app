import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/story_blocks.dart';

/// Keys for a story's sub-headings so the page can scroll to them and know
/// which one is being read.
class StoryOutline {
  StoryOutline(String content) {
    var i = 0;
    for (final b in parseStoryBlocks(content)) {
      if (b.type == StoryBlockType.heading) {
        titles.add(b.text);
        keys.add(GlobalKey(debugLabel: 'outline-${i++}'));
      }
    }
  }

  final List<String> titles = [];
  final List<GlobalKey> keys = [];

  /// The key for the n-th heading in the story, or null past the end.
  GlobalKey? keyAt(int n) => n < keys.length ? keys[n] : null;
}

/// A thin reading-progress bar along the top of the page and, for stories
/// with two or more sub-headings, a row of chips that follows the section being
/// read. Both only show once the reader has scrolled a little.
class ReadingOverlay extends StatelessWidget {
  const ReadingOverlay({
    required this.controller,
    required this.outline,
    required this.child,
    this.topInset = 0,
    super.key,
  });

  final ScrollController controller;
  final StoryOutline outline;
  final Widget child;
  final double topInset;

  int _active() {
    var active = 0;
    for (var i = 0; i < outline.keys.length; i++) {
      final ctx = outline.keys[i].currentContext;
      final box = ctx?.findRenderObject();
      if (box is RenderBox && box.attached) {
        if (box.localToGlobal(Offset.zero).dy <= 160) active = i;
      }
    }
    return active;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        child,
        Positioned(
          top: topInset,
          left: 0,
          right: 0,
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final p =
                  controller.hasClients &&
                      controller.position.hasContentDimensions &&
                      controller.position.maxScrollExtent > 0
                  ? (controller.offset / controller.position.maxScrollExtent)
                        .clamp(0.0, 1.0)
                  : 0.0;
              final scrolled = controller.hasClients && controller.offset > 240;
              final chips = scrolled && outline.titles.length >= 2;
              final active = chips ? _active() : 0;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ExcludeSemantics(
                    child: SizedBox(
                      height: 4,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: p,
                          child: ColoredBox(
                            color: t.accent,
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedSlide(
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    offset: chips ? Offset.zero : const Offset(0, -1.5),
                    child: AnimatedOpacity(
                      duration: reduce
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      opacity: chips ? 1 : 0,
                      child: IgnorePointer(
                        ignoring: !chips,
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          color: t.background.withValues(alpha: 0.94),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (var i = 0; i < outline.titles.length; i++)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: _Chip(
                                      label: outline.titles[i],
                                      active: i == active,
                                      onTap: () {
                                        final ctx =
                                            outline.keys[i].currentContext;
                                        if (ctx != null) {
                                          Scrollable.ensureVisible(
                                            ctx,
                                            alignment: 0.08,
                                            duration: reduce
                                                ? Duration.zero
                                                : const Duration(
                                                    milliseconds: 450,
                                                  ),
                                            curve: Curves.easeInOutCubic,
                                          );
                                        }
                                      },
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
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final radius = t.isNotebook
        ? BorderRadius.circular(999)
        : BorderRadius.zero;
    return Semantics(
      button: true,
      selected: active,
      label: 'Jump to $label',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: active
                  ? t.accent
                  : (t.isNotebook ? t.accentSoft : Colors.transparent),
              borderRadius: radius,
              border: t.isBugle ? Border.all(color: t.ink) : null,
            ),
            child: ExcludeSemantics(
              child: Text(
                label,
                style: t.caption.copyWith(
                  fontWeight: FontWeight.w500,
                  color: active
                      ? Colors.white
                      : (t.isNotebook ? t.accent : t.ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
