import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../story_image.dart';

/// Opens the full-screen photo viewer with a quick fade and gentle scale
/// (instant when the system asks for reduced motion).
Future<void> showPhotoViewer(
  BuildContext context, {
  required List<String> urls,
  int initialIndex = 0,
  List<String?>? captions,
}) {
  final reduce = MediaQuery.disableAnimationsOf(context);
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.transparent,
      transitionDuration: reduce
          ? Duration.zero
          : const Duration(milliseconds: 200),
      reverseTransitionDuration: reduce
          ? Duration.zero
          : const Duration(milliseconds: 160),
      pageBuilder: (_, _, _) => PhotoViewer(
        urls: urls,
        initialIndex: initialIndex,
        captions: captions,
      ),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: 0.97,
            end: 1,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: child,
        ),
      ),
    ),
  );
}

/// Dark full-screen viewer: counter, close button, previous/next arrows,
/// keyboard (Left, Right, Esc), swipe, pinch-zoom, optional caption and a
/// thumbnail strip.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({
    required this.urls,
    this.initialIndex = 0,
    this.captions,
    super.key,
  });

  final List<String> urls;
  final int initialIndex;
  final List<String?>? captions;

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final PageController _controller;
  late int _index;
  bool _zoomed = false;

  int get _count => widget.urls.length;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, _count - 1);
    _controller = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int to) {
    if (to < 0 || to >= _count) return;
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _controller.jumpToPage(to);
    } else {
      _controller.animateToPage(
        to,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _go(_index - 1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _go(_index + 1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 700;
    final caption = widget.captions != null && _index < widget.captions!.length
        ? widget.captions![_index]
        : null;
    final hasCaption = caption != null && caption.trim().isNotEmpty;
    final thumbs = _count > 1;

    final top = wide ? 90.0 : 84.0;
    final bottom =
        (thumbs ? (wide ? 150.0 : 140.0) : 40.0) + (hasCaption ? 40 : 0);
    final side = wide ? 140.0 : 16.0;

    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        label: 'Photo viewer',
        child: Material(
          color: t.viewerBackground,
          child: Stack(
            children: [
              Positioned.fill(
                child: PageView.builder(
                  controller: _controller,
                  physics: _zoomed
                      ? const NeverScrollableScrollPhysics()
                      : const PageScrollPhysics(),
                  itemCount: _count,
                  onPageChanged: (i) => setState(() {
                    _index = i;
                    _zoomed = false;
                  }),
                  itemBuilder: (context, i) => _ZoomablePhoto(
                    key: ValueKey(widget.urls[i]),
                    url: widget.urls[i],
                    padding: EdgeInsets.fromLTRB(side, top, side, bottom),
                    onZoomChanged: (z) {
                      if (i == _index && z != _zoomed) {
                        setState(() => _zoomed = z);
                      }
                    },
                  ),
                ),
              ),
              // Counter and close.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 28 : 16,
                      vertical: wide ? 20 : 16,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Semantics(
                          liveRegion: true,
                          label: 'Photo ${_index + 1} of $_count',
                          child: ExcludeSemantics(
                            child: _Pill(
                              child: Text(
                                '${_index + 1} / $_count',
                                style: t.button.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                        _RoundButton(
                          icon: Icons.close,
                          label: 'Close',
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (wide && _count > 1) ...[
                Positioned(
                  left: 40,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _RoundButton(
                      icon: Icons.chevron_left,
                      label: 'Previous photo',
                      onTap: _index > 0 ? () => _go(_index - 1) : null,
                    ),
                  ),
                ),
                Positioned(
                  right: 40,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _RoundButton(
                      icon: Icons.chevron_right,
                      label: 'Next photo',
                      onTap: _index < _count - 1 ? () => _go(_index + 1) : null,
                    ),
                  ),
                ),
              ],
              if (hasCaption)
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: thumbs ? (wide ? 96 : 90) : 28,
                  child: Text(
                    caption,
                    textAlign: TextAlign.center,
                    style: t.body.copyWith(
                      color: const Color(0xFFD5D9E2),
                      fontSize: wide ? 16 : 15,
                    ),
                  ),
                ),
              if (thumbs)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: wide ? 28 : 28,
                  child: _Thumbnails(
                    urls: widget.urls,
                    current: _index,
                    size: wide ? const Size(64, 44) : const Size(44, 44),
                    onSelect: _go,
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: wide ? null : 6,
                top: wide ? null : null,
                child: wide
                    ? const SizedBox.shrink()
                    : Center(
                        child: Text(
                          thumbs
                              ? 'Swipe to move · pinch to zoom'
                              : 'Pinch to zoom',
                          style: t.caption.copyWith(
                            fontSize: 12,
                            color: const Color(0xFFAEB4C2),
                          ),
                        ),
                      ),
              ),
              if (wide)
                Positioned(
                  right: 28,
                  bottom: 30,
                  child: Text(
                    thumbs
                        ? 'Esc to close · arrow keys to move'
                        : 'Esc to close',
                    style: t.caption.copyWith(
                      fontSize: 12,
                      color: const Color(0xFFAEB4C2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
    ),
    child: child,
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.35,
        child: Material(
          color: Colors.white.withValues(alpha: 0.12),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(icon, color: Colors.white, size: 24),
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumbnails extends StatelessWidget {
  const _Thumbnails({
    required this.urls,
    required this.current,
    required this.size,
    required this.onSelect,
  });

  final List<String> urls;
  final int current;
  final Size size;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < urls.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Semantics(
              button: true,
              selected: i == current,
              label: 'Show photo ${i + 1} of ${urls.length}',
              child: GestureDetector(
                onTap: () => onSelect(i),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Opacity(
                    opacity: i == current ? 1 : 0.6,
                    child: Container(
                      width: size.width,
                      height: size.height,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: i == current
                              ? Colors.white
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: storyImage(
                          urls[i],
                          fit: BoxFit.cover,
                          cacheWidth: 160,
                          errorBuilder: (_, _, _) =>
                              const ColoredBox(color: Color(0xFF2A2E38)),
                        ),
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

/// One page: the photo, contained, pinch-to-zoom and pan.
class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({
    required this.url,
    required this.padding,
    required this.onZoomChanged,
    super.key,
  });

  final String url;
  final EdgeInsets padding;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  final _transform = TransformationController();

  @override
  void initState() {
    super.initState();
    _transform.addListener(() {
      widget.onZoomChanged(_transform.value.getMaxScaleOnAxis() > 1.02);
    });
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _transform,
      minScale: 1,
      maxScale: 4,
      child: Padding(
        padding: widget.padding,
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: storyImage(
              widget.url,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const Center(
                      child: CircularProgressIndicator(color: Colors.white54),
                    ),
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image_outlined,
                color: Colors.white54,
                size: 48,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
