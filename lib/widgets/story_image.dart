import 'package:flutter/material.dart';

/// A story picture from a web address, or from a `data:` address when the
/// editor previews a photo that has not been uploaded yet.
Widget storyImage(
  String url, {
  BoxFit? fit,
  int? cacheWidth,
  Widget Function(BuildContext, Widget, ImageChunkEvent?)? loadingBuilder,
  Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
  Widget Function(BuildContext, Widget, int?, bool)? frameBuilder,
}) {
  if (url.startsWith('data:')) {
    final bytes = Uri.parse(url).data?.contentAsBytes();
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: fit,
        cacheWidth: cacheWidth,
        errorBuilder: errorBuilder,
        frameBuilder: frameBuilder,
      );
    }
  }
  return Image.network(
    url,
    fit: fit,
    cacheWidth: cacheWidth,
    loadingBuilder: loadingBuilder,
    errorBuilder: errorBuilder,
    frameBuilder: frameBuilder,
  );
}
