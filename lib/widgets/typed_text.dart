import 'package:flutter/material.dart';

/// One run of text in a [TypedText].
class TypedSegment {
  const TypedSegment(this.text, [this.style]);

  final String text;
  final TextStyle? style;
}

/// Types its text out once, like a pen writing, then settles. The full text
/// is laid out invisibly underneath so nothing below it jumps while it types.
/// Shows everything at once when the device asks for less motion.
class TypedText extends StatefulWidget {
  const TypedText({
    required this.segments,
    required this.style,
    this.delay = const Duration(milliseconds: 500),
    this.caretColor,
    this.onceKey,
    super.key,
  });

  final List<TypedSegment> segments;
  final TextStyle style;
  final Duration delay;
  final Color? caretColor;

  /// When set, the text types out only the first time this key is seen in a
  /// session; coming back to the page shows it complete.
  final String? onceKey;

  static final Set<String> _played = {};

  /// Forgets what has been played (tests use this).
  @visibleForTesting
  static void resetPlayed() => _played.clear();

  @override
  State<TypedText> createState() => _TypedTextState();
}

class _TypedTextState extends State<TypedText>
    with SingleTickerProviderStateMixin {
  late final int _total = widget.segments.fold(0, (s, e) => s + e.text.length);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.delay + Duration(milliseconds: _total * 42),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final key = widget.onceKey;
    final seen = key != null && !TypedText._played.add(key);
    if (seen || MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  List<TextSpan> _spans(int shown, {bool caret = false}) {
    final out = <TextSpan>[];
    var left = shown;
    for (final s in widget.segments) {
      if (left <= 0) break;
      final take = left < s.text.length ? left : s.text.length;
      out.add(TextSpan(text: s.text.substring(0, take), style: s.style));
      left -= take;
    }
    if (caret) {
      out.add(
        TextSpan(
          text: '|',
          style: TextStyle(color: widget.caretColor ?? Colors.transparent),
        ),
      );
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final full = Text.rich(
      TextSpan(children: _spans(_total)),
      style: widget.style,
    );
    return Semantics(
      label: widget.segments.map((s) => s.text).join().replaceAll('\n', ' '),
      header: true,
      child: ExcludeSemantics(
        child: Stack(
          children: [
            Opacity(opacity: 0, child: full),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final span = _c.duration!.inMilliseconds;
                  final typing =
                      (_c.value * span - widget.delay.inMilliseconds) /
                      (span - widget.delay.inMilliseconds);
                  final shown = (typing.clamp(0.0, 1.0) * _total).floor();
                  final done = _c.isCompleted;
                  return Text.rich(
                    TextSpan(children: _spans(shown, caret: !done)),
                    style: widget.style,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
