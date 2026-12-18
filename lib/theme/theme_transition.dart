import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';

import '../utils/intro_gate.dart';
import 'app_theme.dart';
import 'theme_controller.dart';

/// Where the front page picture used by the Bugle transition lives.
const kFrontPageAsset = 'assets/images/bugle_front_page.webp';

/// Plays a short animation while the app switches theme:
///  - to Bugle: a newspaper front page spins in, holds, then zooms away
///    into the new theme;
///  - to RL Notes: a paper veil fades in, notebook rules draw across it, the
///    theme switches behind it, and the veil lifts away.
///  - night mode on or off: a snapshot of the old look is peeled away, as a
///    circle growing from the toggle (RL Notes) or a sheet rolling off the
///    press (Bugle), revealing the new look underneath.
/// With "reduce motion" on, the theme just changes.
///
/// Sits above the whole app (see `MaterialApp.router(builder:)`).
class ThemeTransitionHost extends StatefulWidget {
  const ThemeTransitionHost({
    required this.controller,
    required this.child,
    this.speed = 1.0,
    this.intro = false,
    this.introGate,
    super.key,
  });

  final ThemeController controller;
  final Widget child;

  /// Multiplies every duration (tests use a small value).
  final double speed;

  /// Plays the current look's animation once when the app first opens or the
  /// page is reloaded. A tap skips it; reduced motion turns it off.
  final bool intro;

  /// Decides whether the opening animation plays this time. By default it
  /// plays once per session and only on the home page (see [shouldPlayIntro]).
  final bool Function()? introGate;

  @override
  State<ThemeTransitionHost> createState() => _ThemeTransitionHostState();
}

enum _Kind { none, newspaper, brand, night }

class _ThemeTransitionHostState extends State<ThemeTransitionHost>
    with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey();
  late final AnimationController _anim = AnimationController(vsync: this);

  _Kind _kind = _Kind.none;
  bool _applied = false;
  VoidCallback? _apply;

  // The opening animation (see [ThemeTransitionHost.intro]).
  bool _introChecked = false;
  bool _intro = false;

  // Night-mode reveal: a picture of the page as it was, and where it starts.
  ui.Image? _snapshot;
  Offset? _nightOrigin;
  bool _nightPress = false;
  Color _nightEdge = Colors.black;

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
    widget.controller.nightHook = _runNight;
    _anim.addListener(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_introChecked) return;
    _introChecked = true;
    if (!widget.intro || MediaQuery.disableAnimationsOf(context)) return;
    if (!(widget.introGate ?? shouldPlayIntro)()) return;
    // Set up before the first frame is built, so the page never flashes
    // before the animation covers it.
    final bugle = widget.controller.id == AppThemeId.bugle;
    _intro = true;
    _applied = true; // nothing to switch: the look is already the right one
    _kind = bugle ? _Kind.newspaper : _Kind.brand;
    // Shorter than the switching version, and the paper veil starts already
    // covering the page instead of fading in.
    final ms = bugle ? _newspaperMs * 0.75 : _brandMs * 0.62;
    final start = bugle ? 0.0 : 0.35 / 5.2;
    _anim.duration = Duration(milliseconds: (ms * widget.speed).round());
    _anim.value = start;
    WidgetsBinding.instance.addPostFrameCallback((_) => _playIntro(start));
  }

  Future<void> _playIntro(double start) async {
    if (!mounted) return;
    final done = Completer<void>();
    void watch(AnimationStatus s) {
      if (s == AnimationStatus.completed && !done.isCompleted) done.complete();
    }

    _anim.addStatusListener(watch);
    _anim.forward(from: start);
    await done.future;
    _anim.removeStatusListener(watch);
    if (!mounted) return;
    setState(() {
      _kind = _Kind.none;
      _intro = false;
    });
  }

  void _skipIntro() {
    if (!_intro || !_anim.isAnimating) return;
    _anim.animateTo(
      1,
      duration: Duration(milliseconds: (300 * widget.speed).round()),
      curve: Curves.easeOut,
    );
  }

  @override
  void didUpdateWidget(ThemeTransitionHost old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.transitionHook = null;
      old.controller.nightHook = null;
      widget.controller.transitionHook = _run;
      widget.controller.nightHook = _runNight;
    }
  }

  @override
  void dispose() {
    widget.controller.transitionHook = null;
    widget.controller.nightHook = null;
    _snapshot?.dispose();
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
      _anim.duration = Duration(
        milliseconds: (_newspaperMs * widget.speed).round(),
      );
      await _anim.forward(from: 0);
      if (!_applied) apply();
    } else {
      // A soft paper veil with the RL mark; the theme switches behind it.
      setState(() => _kind = _Kind.brand);
      _anim.duration = Duration(
        milliseconds: (_brandMs * widget.speed).round(),
      );
      await _anim.forward(from: 0);
      if (!_applied) apply();
    }
    if (!mounted) return;
    setState(() => _kind = _Kind.none);
  }

  Future<void> _runNight(bool night, Offset? origin, VoidCallback apply) async {
    if (_kind != _Kind.none) return; // one at a time
    if (MediaQuery.of(context).disableAnimations) {
      apply();
      return;
    }
    final boundary = _boundary.currentContext?.findRenderObject();
    final ratio = View.of(context).devicePixelRatio;
    final press = widget.controller.id == AppThemeId.bugle;
    final edge = widget.controller.theme.accent;
    ui.Image? shot;
    try {
      if (boundary is RenderRepaintBoundary) {
        shot = await boundary
            .toImage(pixelRatio: ratio)
            .timeout(const Duration(seconds: 2));
      }
    } catch (error) {
      debugPrint('Could not capture the page for the transition: $error');
    }
    if (!mounted) {
      shot?.dispose();
      return;
    }
    if (shot == null) {
      apply();
      return;
    }
    _snapshot = shot;
    _nightOrigin = origin;
    _nightPress = press;
    _nightEdge = edge;
    setState(() => _kind = _Kind.night);
    apply(); // the new look is underneath from the first frame
    final ms = press ? 1100 : 1000;
    _anim.duration = Duration(milliseconds: (ms * widget.speed).round());
    await _anim.forward(from: 0);
    if (!mounted) return;
    setState(() => _kind = _Kind.none);
    _snapshot?.dispose();
    _snapshot = null;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        RepaintBoundary(key: _boundary, child: widget.child),
        if (_kind != _Kind.none)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _skipIntro,
              child: AbsorbPointer(
                child: AnimatedBuilder(
                  animation: _anim,
                  builder: (context, _) => switch (_kind) {
                    _Kind.newspaper => _Newspaper(t: _anim.value),
                    _Kind.night => _NightReveal(
                      t: _anim.value,
                      snapshot: _snapshot,
                      origin: _nightOrigin,
                      press: _nightPress,
                      edge: _nightEdge,
                    ),
                    _ => _BrandVeil(
                      t: _anim.value,
                      night: widget.controller.night,
                    ),
                  },
                ),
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
  const _BrandVeil({required this.t, this.night = false})
    : super(key: const Key('ruled-veil'));
  final double t;
  final bool night;

  // The whole animation lasts this many seconds at normal speed.
  static const _total = 5.2;
  static const _gap = 44.0;

  @override
  Widget build(BuildContext context) {
    final nb = AppTheme.of(AppThemeId.notebook, night: night);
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

              final longest = _noteLines.reduce(
                (a, b) => a.length > b.length ? a : b,
              );
              final size = (40 * avail / width(longest, 40)).clamp(22.0, 46.0);

              // Lines sit on the rules; the block is centred on the page.
              final y0 = (box.maxHeight / 2 - _gap).roundToDouble();
              final kids = <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RulesPainter(
                      sec,
                      nb.accent,
                      margin,
                      y0 % _gap,
                      _gap,
                    ),
                  ),
                ),
              ];

              Offset? pen;
              for (var i = 0; i < _noteLines.length; i++) {
                final start = 1.0 + i * 1.15;
                final p = Curves.easeInOut.transform(
                  ((sec - start) / 1.0).clamp(0.0, 1.0),
                );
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
                  pen = Offset(
                    left + w * p,
                    y0 + i * _gap + math.sin(sec * 22) * 2,
                  );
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
      final p = Curves.easeOut.transform(
        ((sec - 0.15 - i * 0.05) / 0.6).clamp(0.0, 1.0),
      );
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
  const _Newspaper({required this.t}) : super(key: const Key('newspaper'));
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

/// Draws the page as it was before the switch, minus a growing hole (circle
/// from the toggle) or a sheet rolling away from the left (press), so the new
/// look shows through.
class _NightReveal extends StatelessWidget {
  const _NightReveal({
    required this.t,
    required this.snapshot,
    required this.origin,
    required this.press,
    required this.edge,
  }) : super(key: const Key('night-reveal'));

  final double t;
  final ui.Image? snapshot;
  final Offset? origin;
  final bool press;
  final Color edge;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _NightPainter(t, snapshot, origin, press, edge),
      size: Size.infinite,
    );
  }
}

class _NightPainter extends CustomPainter {
  _NightPainter(this.t, this.image, this.origin, this.press, this.edge);

  final double t;
  final ui.Image? image;
  final Offset? origin;
  final bool press;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    final img = image;
    if (img == null) return;
    final full = Offset.zero & size;
    final p = Curves.easeInOutCubic.transform(t.clamp(0.0, 1.0));
    final src = Rect.fromLTWH(
      0,
      0,
      img.width.toDouble(),
      img.height.toDouble(),
    );

    canvas.save();
    if (press) {
      final x = size.width * p;
      canvas.clipRect(Rect.fromLTRB(x, 0, size.width, size.height));
      canvas.drawImageRect(img, src, full, Paint());
      canvas.restore();
      // A bar at the roller's edge, with a soft shadow on the old sheet.
      final bar = Rect.fromLTWH(x - 5, 0, 10, size.height);
      if (p > 0 && p < 1) {
        canvas.drawRect(
          Rect.fromLTWH(x + 5, 0, 14, size.height),
          Paint()..color = const Color(0x33000000),
        );
        canvas.drawRect(bar, Paint()..color = edge);
      }
      return;
    }

    final c = origin ?? full.center;
    final far = [
      (c - full.topLeft).distance,
      (c - full.topRight).distance,
      (c - full.bottomLeft).distance,
      (c - full.bottomRight).distance,
    ].reduce(math.max);
    final radius = far * p;
    final hole = Path.combine(
      PathOperation.difference,
      Path()..addRect(full),
      Path()..addOval(Rect.fromCircle(center: c, radius: radius)),
    );
    canvas.clipPath(hole);
    canvas.drawImageRect(img, src, full, Paint());
    canvas.restore();
    if (p > 0 && p < 1) {
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = edge.withValues(alpha: 0.55 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_NightPainter old) =>
      old.t != t || old.image != image || old.origin != origin;
}
