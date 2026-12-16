import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'photo_viewer.dart';

/// The photos of a story, laid out by how many there are:
///  - 1: full width, natural proportions
///  - 2: side by side
///  - 3: one large photo on top, two below
///  - 4+: the same as 3, with a "+N" tile on the last one
/// Tiles crop their photo to fit; the viewer shows it uncropped.
class PostGallery extends StatelessWidget {
  const PostGallery({required this.urls, this.captions, super.key});

  final List<String> urls;
  final List<String?>? captions;

  void _open(BuildContext context, int index) =>
      showPhotoViewer(context, urls: urls, initialIndex: index, captions: captions);

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (urls.isEmpty) return const SizedBox.shrink();

    final narrow = MediaQuery.sizeOf(context).width < 600;
    final gap = t.isNotebook ? (narrow ? 10.0 : 14.0) : 2.0;
    final total = urls.length;
    final shown = total > 3 ? 3 : total;
    final extra = total - shown;

    Widget tile(int i, {double? aspect, double? height}) => _Tile(
      url: urls[i],
      index: i,
      total: total,
      aspectRatio: aspect,
      height: height,
      more: i == shown - 1 && extra > 0 ? extra : 0,
      onTap: () => _open(context, i),
    );

    final Widget layout;
    if (total == 1) {
      layout = _SingleTile(url: urls[0], onTap: () => _open(context, 0));
    } else if (total == 2) {
      layout = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: tile(0, aspect: narrow ? 3 / 4 : 4 / 3)),
          SizedBox(width: gap),
          Expanded(child: tile(1, aspect: narrow ? 3 / 4 : 4 / 3)),
        ],
      );
    } else {
      layout = Column(
        children: [
          tile(0, aspect: narrow ? 4 / 3 : 21 / 9),
          SizedBox(height: gap),
          Row(
            children: [
              Expanded(child: tile(1, aspect: 4 / 3)),
              SizedBox(width: gap),
              Expanded(child: tile(2, aspect: 4 / 3)),
            ],
          ),
        ],
      );
    }

    final framed = t.isBugle
        ? Container(
            decoration: BoxDecoration(
              color: t.ink,
              border: Border.all(color: t.ink, width: 2),
              boxShadow: [BoxShadow(color: t.ink, offset: const Offset(4, 4))],
            ),
            child: layout,
          )
        : layout;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          framed,
          if (t.isNotebook) ...[
            const SizedBox(height: 10),
            Text(
              total == 1 ? 'Tap the photo to view it full size.' : 'Tap a photo to view it full size.',
              style: t.caption,
            ),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.url,
    required this.index,
    required this.total,
    required this.onTap,
    this.aspectRatio,
    this.height,
    this.more = 0,
  });

  final String url;
  final int index;
  final int total;
  final double? aspectRatio;
  final double? height;
  final int more;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final radius = t.isNotebook ? 16.0 : 0.0;

    Widget body = Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: t.isNotebook ? t.accentSoft : Colors.grey.shade200),
        Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Icon(Icons.broken_image_outlined, color: t.muted),
        ),
        if (more > 0)
          ColoredBox(
            color: Colors.black.withValues(alpha: 0.55),
            child: Center(
              child: Text(
                '+$more',
                style: t.headline.copyWith(fontSize: 34, color: Colors.white),
              ),
            ),
          ),
        _PhotoLabel(index: index, total: total),
      ],
    );

    body = ClipRRect(borderRadius: BorderRadius.circular(radius), child: body);
    body = aspectRatio != null
        ? AspectRatio(aspectRatio: aspectRatio!, child: body)
        : SizedBox(height: height, child: body);

    return Semantics(
      button: true,
      label: more > 0
          ? 'Open photo viewer, $more more photos'
          : 'Open photo ${index + 1} of $total',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: t.isNotebook ? t.cardShadow : null,
            ),
            child: ExcludeSemantics(child: body),
          ),
        ),
      ),
    );
  }
}

/// A single photo: full width at its natural proportions (capped in height).
class _SingleTile extends StatelessWidget {
  const _SingleTile({required this.url, required this.onTap});

  final String url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final radius = t.isNotebook ? 16.0 : 0.0;
    return Semantics(
      button: true,
      label: 'Open photo',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: t.isNotebook ? t.cardShadow : null,
            ),
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 640),
                  child: Image.network(
                    url,
                    width: double.infinity,
                    fit: BoxFit.fitWidth,
                    frameBuilder: (context, child, frame, sync) => frame == null && !sync
                        ? SizedBox(
                            height: 320,
                            child: ColoredBox(
                              color: t.isNotebook ? t.accentSoft : Colors.grey.shade200,
                            ),
                          )
                        : child,
                    errorBuilder: (_, _, _) => SizedBox(
                      height: 200,
                      child: Center(
                        child: Icon(Icons.broken_image_outlined, color: t.muted),
                      ),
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

class _PhotoLabel extends StatelessWidget {
  const _PhotoLabel({required this.index, required this.total});

  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (t.isBugle) {
      return Positioned(
        bottom: 10,
        left: 0,
        right: 0,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            color: t.link,
            child: Text(
              AppCopy.photoCaptionBugle(index + 1, total),
              style: TextStyle(
                color: t.surface,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      );
    }
    return Positioned(
      left: 12,
      bottom: 10,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          AppCopy.photoCaptionNotebook(index + 1, total),
          style: t.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w500, color: t.ink),
        ),
      ),
    );
  }
}
