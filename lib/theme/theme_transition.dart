import 'dart:math' as math;


import 'package:flutter/material.dart';

import 'package:google_fonts/google_fonts.dart';

import 'app_theme.dart';
import 'theme_controller.dart';

/// Where the front page picture used by the Bugle transition lives.
const kFrontPageAsset = 'assets/images/bugle_front_page.webp';

/// Plays a short animation while the app switches theme:
///  - to Bugle: a newspaper front page spins in, holds, then zooms away
///    into the new theme;
///  - to RL Notes: a paper veil fades in, notebook rules draw across it, the
///    theme switches behind it, and the veil lifts away.
/// With "reduce motion" on, the theme just changes.
///
/// Sits above the whole app (see `MaterialApp.router(builder:)`).
class ThemeTransitionHost extends StatefulWidget {
  const ThemeTransitionHost({
    required this.controller,
    required this.child,
    this.speed = 1.0,
    super.key,
  });

  final ThemeController controller;
  final Widget child;

  /// Multiplies every duration (tests use a small value).
  final double speed;

  @override
  State<ThemeTransitionHost> createState() => _ThemeTransitionHostState();
}

enum _Kind { none, newspaper, brand }

class _ThemeTransitionHostState extends State<ThemeTransitionHost>
    with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey();
  late final AnimationController _anim = AnimationController(vsync: this);

  _Kind _kind = _Kind.none;
  bool _applied = false;
  VoidCallback? _apply;

  // Newspaper timeline, as fractions of the whole animation.
  static const _spinEnd = 0.66;
  static const _holdEnd = 0.77;
  static const _newspaperMs = 3200;
  static const _brandMs = 5200;
  // The brand veil is fully opaque from here; swap the theme then.
  static const _brandSwapAt = 0.1;

  @override
  void initState() {
    super.initState();
    widget.controller.transitionHook = _run;
    _anim.addListener(_onTick);
  }

  @override
  void didUpdateWidget(ThemeTransitionHost old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.transitionHook = null;
      widget.controller.transitionHook = _run;
    }
  }

  @override
  void dispose() {
    widget.controller.transitionHook = null;
    _anim.dispose();
    super.dispose();
  }

  void _onTick() {
    // Swap the theme once the picture starts to zoom away, so the new page is
    // what gets revealed behind it.
    final swapAt = _kind == _Kind.newspaper ? _holdEnd : _brandSwapAt;
    if (_kind != _Kind.none && !_applied && _anim.value >= swapAt) {
      _applied = true;
      _apply?.call();
    }
  }

  Future<void> _run(AppThemeId target, VoidCallback apply) async {
    if (_kind != _Kind.none) return; // one at a time
    if (MediaQuery.of(context).disableAnimations) {
      apply();
      return;
    }
    _apply = apply;
    _applied = false;

    if (target == AppThemeId.bugle) {
      setState(() => _kind = _Kind.newspaper);
      _anim.duration = Duration(milliseconds: (_newspaperMs * widget.speed).round());
      await _anim.forward(from: 0);
      if (!_applied) apply();
    } else {
      // A soft paper veil with the RL mark; the theme switches behind it.
      setState(() => _kind = _Kind.brand);
      _anim.duration = Duration(milliseconds: (_brandMs * widget.speed).round());
      await _anim.forward(from: 0);
      if (!_applied) apply();
    }
    if (!mounted) return;
    setState(() => _kind = _Kind.none);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        RepaintBoundary(key: _boundary, child: widget.child),
        if (_kind != _Kind.none)
          Positioned.fill(
            child: AbsorbPointer(
              child: AnimatedBuilder(
                animation: _anim,
                builder: (context, _) => _kind == _Kind.newspaper
                    ? _Newspaper(t: _anim.value)
                    : _BrandVeil(t: _anim.value),
              ),
            ),
          ),
      ],
    );
  }
}

/// "Taking notes": a paper veil fades in, notebook rules draw across it and a
/// pen writes a short quote by hand, line by line. The theme switches behind
/// the veil, which then fades away.
const _noteLines = [
  'The first draft is',
  'just you telling yourself',
  'the story.',
];

class _BrandVeil extends StatelessWidget {
  const _BrandVeil({required this.t}) : super(key: const Key('ruled-veil'));
  final double t;

  // The whole animation lasts this many seconds at normal speed.
  static const _total = 5.2;
  static const _gap = 44.0;

  @override
  Widget build(BuildContext context) {
    final nb = AppTheme.notebook;
    final sec = t * _total;

    double veil = 1;
    double lift = 0;
    if (sec < 0.35) {
      veil = Curves.easeOut.transform(sec / 0.35);
    } else if (sec > 4.6) {
      final p = Curves.easeInOut.transform(((sec - 4.6) / 0.6).clamp(0.0, 1.0));
      veil = 1 - p;
      lift = -24 * p;
    }

    return Transform.translate(
      offset: Offset(0, lift),
      child: Opacity(
        opacity: veil,
        child: ColoredBox(
          color: nb.background,
          child: LayoutBuilder(
            builder: (context, box) {
              final narrow = box.maxWidth < 600;
              final margin = narrow ? 36.0 : 72.0;
              final left = margin + 16;
              final avail = box.maxWidth - left - 20;

              // Size the handwriting so the longest line fits the page.
              TextStyle style(double size, Color c) => GoogleFonts.caveat(
                    fontSize: size,
                    fontWeight: FontWeight.w600,
                    height: 1,
                    color: c,
                    decoration: TextDecoration.none,
                  );
              double width(String s, double size) {
                final tp = TextPainter(
                  text: TextSpan(text: s, style: style(size, nb.ink)),
                  textDirection: TextDirection.ltr,
                )..layout();
                return tp.width;
              }

              final longest = _noteLines.reduce((a, b) => a.length > b.length ? a : b);
              final size = (40 * avail / width(longest, 40)).clamp(22.0, 46.0);

              // Lines sit on the rules; the block is centred on the page.
              final y0 = (box.maxHeight / 2 - _gap).roundToDouble();
              final kids = <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RulesPainter(sec, nb.accent, margin, y0 % _gap, _gap),
                  ),
                ),
              ];

              Offset? pen;
              for (var i = 0; i < _noteLines.length; i++) {
                final start = 1.0 + i * 1.15;
                final p = Curves.easeInOut
                    .transform(((sec - start) / 1.0).clamp(0.0, 1.0));
                final color = i == _noteLines.length - 1 ? nb.accent : nb.ink;
                final w = width(_noteLines[i], size);
                final top = y0 + i * _gap - size + 6;
                kids.add(
                  Positioned(
                    left: left,
                    top: top,
                    child: ClipRect(
                      clipper: _RevealClipper(p),
                      child: Padding(
                        padding: EdgeInsets.only(right: size * 0.35),
                        child: Text(
                          _noteLines[i],
                          softWrap: false,
                          style: style(size, color),
                        ),
                      ),
                    ),
                  ),
                );
                if (p > 0 && p < 1) {
                  pen = Offset(left + w * p, y0 + i * _gap + math.sin(sec * 22) * 2);
                }
              }
              if (pen != null) {
                kids.add(
                  Positioned(
                    left: pen.dx - 3,
                    top: pen.dy - 24,
                    child: Icon(Icons.edit, size: 26, color: nb.ink),
                  ),
                );
              }
              return Stack(children: kids);
            },
          ),
        ),
      ),
    );
  }
}

class _RevealClipper extends CustomClipper<Rect> {
  _RevealClipper(this.p);
  final double p;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * p, size.height);

  @override
  bool shouldReclip(_RevealClipper old) => old.p != p;
}

class _RulesPainter extends CustomPainter {
  _RulesPainter(this.sec, this.color, this.margin, this.offset, this.gap);
  final double sec;
  final Color color;
  final double margin;
  final double offset;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    var i = 0;
    for (var y = offset + gap; y < size.height; y += gap, i++) {
      final p = Curves.easeOut
          .transform(((sec - 0.15 - i * 0.05) / 0.6).clamp(0.0, 1.0));
      if (p <= 0) continue;
      canvas.drawLine(Offset(0, y), Offset(size.width * p, y), paint);
    }
    final m = Curves.easeOut.transform(((sec - 0.1) / 0.7).clamp(0.0, 1.0));
    canvas.drawLine(
      Offset(margin, 0),
      Offset(margin, size.height * m),
      Paint()
        ..color = const Color(0xFFE0524D).withValues(alpha: 0.55)
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_RulesPainter old) => old.sec != sec || old.color != color;
}

class _Newspaper extends StatelessWidget {
  const _Newspaper({required this.t});
  final double t;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    const spinEnd = _ThemeTransitionHostState._spinEnd;
    const holdEnd = _ThemeTransitionHostState._holdEnd;

    double scale;
    double turns = 3; // 3 full turns = 1080 degrees
    double opacity = 1;
    double dim;

    if (t < spinEnd) {
      final p = Curves.easeOutCubic.transform(t / spinEnd);
      scale = 0.04 + 0.96 * p + 0.04 * math.sin(p * math.pi); // small overshoot
      turns = 3 * p;
      opacity = (t / (spinEnd * 0.1)).clamp(0.0, 1.0);
      dim = 0.45 * (t / (spinEnd * 0.3)).clamp(0.0, 1.0);
    } else if (t < holdEnd) {
      scale = 1;
      dim = 0.45;
    } else {
      final p = Curves.easeIn.transform((t - holdEnd) / (1 - holdEnd));
      scale = 1 + 1.4 * p;
      opacity = 1 - p;
      dim = 0.45 * (1 - p);
    }

    // A tall page, as big as fits (3:4).
    final height = math.min(size.height * 0.82, size.width * 0.9 * 4 / 3);
    final width = height * 3 / 4;

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: Colors.black.withValues(alpha: dim)),
        Center(
          child: Opacity(
            opacity: opacity,
            child: Transform.rotate(
              angle: turns * 2 * math.pi,
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: width,
                  height: height,
                  decoration: const BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x59000000),
                        blurRadius: 28,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    kFrontPageAsset,
                    fit: BoxFit.cover,
                    // Keep the app readable if the picture ever fails to load.
                    errorBuilder: (context, error, stack) =>
                        const ColoredBox(color: Color(0xFFEDE6D6)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
