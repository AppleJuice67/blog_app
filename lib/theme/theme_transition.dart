import 'dart:math' as math;
import 'dart:ui' as ui;


import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'app_theme.dart';
import 'theme_controller.dart';

/// Where the front page picture used by the Bugle transition lives.
const kFrontPageAsset = 'assets/images/bugle_front_page.webp';

/// Plays a short animation while the app switches theme:
///  - to Bugle: a newspaper front page spins in, holds, then zooms away
///    into the new theme;
///  - to RL Notes: the old page fades out, revealing the new one.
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

enum _Kind { none, newspaper, fade }

class _ThemeTransitionHostState extends State<ThemeTransitionHost>
    with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey();
  late final AnimationController _anim = AnimationController(vsync: this);

  _Kind _kind = _Kind.none;
  ui.Image? _snapshot;
  bool _applied = false;
  VoidCallback? _apply;

  // Newspaper timeline, as fractions of the whole animation.
  static const _spinEnd = 0.66;
  static const _holdEnd = 0.77;
  static const _newspaperMs = 3200;
  static const _fadeMs = 1000;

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
    _snapshot?.dispose();
    super.dispose();
  }

  void _onTick() {
    // Swap the theme once the picture starts to zoom away, so the new page is
    // what gets revealed behind it.
    if (_kind == _Kind.newspaper && !_applied && _anim.value >= _holdEnd) {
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
      // Photograph the old page, switch underneath, then fade the photo away.
      ui.Image? shot;
      try {
        final boundary =
            _boundary.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        shot = await boundary?.toImage(
          pixelRatio: MediaQuery.of(context).devicePixelRatio,
        );
      } catch (_) {
        shot = null;
      }
      if (!mounted) return;
      apply();
      if (shot == null) return;
      _snapshot?.dispose();
      _snapshot = shot;
      setState(() => _kind = _Kind.fade);
      _anim.duration = Duration(milliseconds: (_fadeMs * widget.speed).round());
      await _anim.forward(from: 0);
    }
    if (!mounted) return;
    setState(() {
      _kind = _Kind.none;
      _snapshot?.dispose();
      _snapshot = null;
    });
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
                    : _FadeOut(t: _anim.value, image: _snapshot!),
              ),
            ),
          ),
      ],
    );
  }
}

class _FadeOut extends StatelessWidget {
  const _FadeOut({required this.t, required this.image});
  final double t;
  final ui.Image image;

  @override
  Widget build(BuildContext context) {
    final eased = Curves.easeInOut.transform(t);
    return Opacity(
      opacity: 1 - eased,
      child: Transform.translate(
        offset: Offset(0, -12 * eased),
        child: RawImage(image: image, fit: BoxFit.fill),
      ),
    );
  }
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
