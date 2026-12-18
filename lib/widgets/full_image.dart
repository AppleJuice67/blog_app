import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'story_image.dart';

/// Shows a picture in full, never cropped. Any space left over (when the
/// picture's shape differs from the box) is filled with a soft blurred copy of
/// the same picture, so cards stay tidy at every size.
class FullImage extends StatelessWidget {
  const FullImage({
    required this.url,
    this.background = const Color(0xFFEDE9E0),
    this.onError,
    super.key,
  });

  final String url;
  final Color background;
  final Widget Function()? onError;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: background),
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: 22,
              sigmaY: 22,
              tileMode: TileMode.clamp,
            ),
            child: Opacity(
              opacity: 0.6,
              child: storyImage(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          storyImage(
            url,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) =>
                onError?.call() ?? const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
