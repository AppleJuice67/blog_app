import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/reading_size.dart';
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
          right: 16,
          bottom: 16,
          child: _ReaderTools(controller: controller, reduce: reduce),
        ),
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

/// Small floating tools: text size, and a way back to the top once the reader
/// has scrolled a while.
/// On narrow screens the tools would cover the text, so they slide away while
/// the reader scrolls down and come back when they scroll up or reach the end.
class _ReaderTools extends StatefulWidget {
  const _ReaderTools({required this.controller, required this.reduce});

  final ScrollController controller;
  final bool reduce;

  @override
  State<_ReaderTools> createState() => _ReaderToolsState();
}

class _ReaderToolsState extends State<_ReaderTools> {
  double _last = 0;
  bool _shown = true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    final c = widget.controller;
    if (!c.hasClients) return;
    final offset = c.offset;
    final delta = offset - _last;
    _last = offset;
    final nearEnd =
        c.position.hasContentDimensions &&
        offset >= c.position.maxScrollExtent - 48;
    bool next = _shown;
    if (nearEnd || offset < 120 || delta < -6) {
      next = true;
    } else if (delta > 6) {
      next = false;
    }
    if (next != _shown) setState(() => _shown = next);
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final show = !narrow || _shown;
    final d = widget.reduce ? Duration.zero : const Duration(milliseconds: 220);
    return AnimatedSlide(
      duration: d,
      curve: Curves.easeOutCubic,
      offset: show ? Offset.zero : const Offset(0, 1.6),
      child: AnimatedOpacity(
        duration: d,
        opacity: show ? 1 : 0,
        child: IgnorePointer(
          ignoring: !show,
          child: _ReaderToolsBody(
            controller: widget.controller,
            reduce: widget.reduce,
          ),
        ),
      ),
    );
  }
}

class _ReaderToolsBody extends StatelessWidget {
  const _ReaderToolsBody({required this.controller, required this.reduce});

  final ScrollController controller;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final radius = t.isNotebook
        ? BorderRadius.circular(999)
        : BorderRadius.zero;

    Widget tool({
      required String label,
      required VoidCallback onTap,
      required Widget child,
    }) => Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: SizedBox(width: 44, height: 44, child: Center(child: child)),
        ),
      ),
    );

    return ListenableBuilder(
      listenable: Listenable.merge([controller, ReadingSize.scale]),
      builder: (context, _) {
        final far = controller.hasClients && controller.offset > 700;
        final dim = t.muted;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedOpacity(
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              opacity: far ? 1 : 0,
              child: IgnorePointer(
                ignoring: !far,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: t.accent,
                    shape: RoundedRectangleBorder(borderRadius: radius),
                    child: tool(
                      label: 'Back to top',
                      onTap: () => controller.animateTo(
                        0,
                        duration: reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 600),
                        curve: Curves.easeInOutCubic,
                      ),
                      child: Icon(Icons.arrow_upward, color: t.onAccent),
                    ),
                  ),
                ),
              ),
            ),
            Material(
              color: t.surface,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(color: t.isNotebook ? t.hairline : t.ink),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  tool(
                    label: 'Smaller text',
                    onTap: ReadingSize.smaller,
                    child: Text(
                      'A',
                      style: t.caption.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ReadingSize.canShrink ? t.ink : dim,
                      ),
                    ),
                  ),
                  tool(
                    label: 'Larger text',
                    onTap: ReadingSize.bigger,
                    child: Text(
                      'A',
                      style: t.caption.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: ReadingSize.canGrow ? t.ink : dim,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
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
                      ? t.onAccent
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
