import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Gently pulses everything under it while content is loading. Stands still
/// when the device asks for less motion.
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({required this.child, super.key});

  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!MediaQuery.disableAnimationsOf(context)) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) => Opacity(
          opacity: 1 - 0.55 * Curves.easeInOut.transform(_c.value),
          child: child,
        ),
      ),
    );
  }
}

/// A grey placeholder bar or block, in the current theme's shape.
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({this.width, this.height = 14, super.key});

  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: t.ink.withValues(alpha: t.night ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(t.isNotebook ? 6 : 0),
      ),
    );
  }
}

class _StorySkeleton extends StatelessWidget {
  const _StorySkeleton();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(t.isNotebook ? t.radiusCard : 0),
        border: Border.all(
          color: t.isNotebook ? t.hairline : t.ink,
          width: t.isNotebook ? 1 : 2,
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBlock(height: 150),
          SizedBox(height: 16),
          SkeletonBlock(width: 70, height: 10),
          SizedBox(height: 12),
          SkeletonBlock(height: 18),
          SizedBox(height: 8),
          SkeletonBlock(width: 180, height: 18),
          SizedBox(height: 14),
          SkeletonBlock(height: 12),
          SizedBox(height: 6),
          SkeletonBlock(width: 220, height: 12),
        ],
      ),
    );
  }
}

/// Placeholder cards shown where the story list will appear.
class FeedSkeleton extends StatelessWidget {
  const FeedSkeleton({this.count = 3, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1000 ? 3 : (width >= 700 ? 2 : 1);
    const gap = 20.0;
    return Semantics(
      label: 'Loading stories',
      liveRegion: true,
      child: SkeletonPulse(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < count; i++)
                    SizedBox(width: w, child: const _StorySkeleton()),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Placeholder for a story page while it loads.
class ArticleSkeleton extends StatelessWidget {
  const ArticleSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading story',
      liveRegion: true,
      child: SkeletonPulse(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: const Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBlock(width: 80, height: 10),
                  SizedBox(height: 16),
                  SkeletonBlock(height: 30),
                  SizedBox(height: 10),
                  SkeletonBlock(width: 260, height: 30),
                  SizedBox(height: 28),
                  SkeletonBlock(height: 14),
                  SizedBox(height: 10),
                  SkeletonBlock(height: 14),
                  SizedBox(height: 10),
                  SkeletonBlock(height: 14),
                  SizedBox(height: 10),
                  SkeletonBlock(width: 300, height: 14),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
