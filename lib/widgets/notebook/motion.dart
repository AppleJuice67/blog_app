import 'package:flutter/material.dart';

/// Fades a widget in while it slides up a little, once, after [delay].
/// Does nothing (shows the child at once) when the device asks for less motion.
class FadeUp extends StatefulWidget {
  const FadeUp({
    required this.child,
    this.delay = Duration.zero,
    this.offset = 18,
    super.key,
  });

  final Widget child;
  final Duration delay;
  final double offset;

  @override
  State<FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<FadeUp> with SingleTickerProviderStateMixin {
  static const _run = Duration(milliseconds: 600);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.delay + _run,
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Interval(
      widget.delay.inMilliseconds / (widget.delay + _run).inMilliseconds,
      1,
      curve: Curves.easeOutCubic,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _a.value,
        child: Transform.translate(
          offset: Offset(0, (1 - _a.value) * widget.offset),
          child: child,
        ),
      ),
    );
  }
}

/// Fades its child in, once, the first time it scrolls into view. Shows at
/// once when there is nothing to scroll in or the device asks for less motion.
class ScrollReveal extends StatefulWidget {
  const ScrollReveal({required this.child, super.key});

  final Widget child;

  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal> {
  bool _shown = false;
  ScrollPosition? _pos;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shown) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _shown = true;
      return;
    }
    final pos = Scrollable.maybeOf(context)?.position;
    if (pos == null) {
      _shown = true;
      return;
    }
    if (!identical(pos, _pos)) {
      _pos?.removeListener(_check);
      _pos = pos..addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_shown || !mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top < MediaQuery.sizeOf(context).height * 0.92) {
      _pos?.removeListener(_check);
      setState(() => _shown = true);
    }
  }

  @override
  void dispose() {
    _pos?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOut,
      opacity: _shown ? 1 : 0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        offset: _shown ? Offset.zero : const Offset(0, 0.03),
        child: widget.child,
      ),
    );
  }
}

/// Shrinks its child slightly while a pointer is pressed on it. Listens to the
/// raw pointer, so it never competes with the child's own tap handling.
class PressScale extends StatefulWidget {
  const PressScale({required this.child, this.scale = 0.97, super.key});

  final Widget child;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !reduce ? widget.scale : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Slams its child in like a headline hitting the page: it starts a touch too
/// large and a touch transparent, then settles with a small overshoot.
class StampIn extends StatefulWidget {
  const StampIn({required this.child, this.delay = Duration.zero, super.key});

  final Widget child;
  final Duration delay;

  @override
  State<StampIn> createState() => _StampInState();
}

class _StampInState extends State<StampIn> with SingleTickerProviderStateMixin {
  static const _run = Duration(milliseconds: 520);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.delay + _run,
  );
  late final double _from =
      widget.delay.inMilliseconds / (widget.delay + _run).inMilliseconds;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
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

  @override
  Widget build(BuildContext context) {
    final scale = CurvedAnimation(
      parent: _c,
      curve: Interval(_from, 1, curve: Curves.easeOutBack),
    );
    final fade = CurvedAnimation(
      parent: _c,
      curve: Interval(_from, 1, curve: Curves.easeOut),
    );
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: fade.value.clamp(0.0, 1.0),
        child: Transform.scale(scale: 1.06 - 0.06 * scale.value, child: child),
      ),
    );
  }
}

/// Hard-shadow "printed" press effect: on hover the card lifts up and left and
/// its shadow grows; while pressed it sinks into the page and the shadow nearly
/// disappears. [builder] gets the shadow offset and the card's shift.
class HardShadowPress extends StatefulWidget {
  const HardShadowPress({
    required this.builder,
    this.baseShadow = 3,
    super.key,
  });

  final Widget Function(BuildContext context, double shadow, double shift)
  builder;
  final double baseShadow;

  @override
  State<HardShadowPress> createState() => _HardShadowPressState();
}

class _HardShadowPressState extends State<HardShadowPress> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final base = widget.baseShadow;
    final active = !reduce;
    final shadow = active && _down ? 1.0 : (active && _hover ? base + 3 : base);
    final shift = active && _down ? base - 1 : (active && _hover ? -2.0 : 0.0);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (_) => setState(() => _down = true),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: TweenAnimationBuilder<Offset>(
          tween: Tween(end: Offset(shadow, shift)),
          duration: reduce ? Duration.zero : const Duration(milliseconds: 130),
          curve: Curves.easeOut,
          builder: (context, v, _) => widget.builder(context, v.dx, v.dy),
        ),
      ),
    );
  }
}
