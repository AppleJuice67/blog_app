import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// The RL Notes logo mark: an ink disc holding a soft italic lowercase "rl"
/// with a small indigo dot, like a drop of ink. Everything scales from [size],
/// so one widget serves the nav bar, footer and larger lockups.
class RlMark extends StatelessWidget {
  const RlMark({this.size = 32, super.key});

  final double size;

  /// The dot colour; light enough to read on the dark disc.
  static const Color cursor = Color(0xFF8E9BFF);

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final u = size / 32;
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: t.ink, shape: BoxShape.circle),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'rl',
                style: t.headline.copyWith(
                  fontSize: 17 * u,
                  height: 1,
                  fontStyle: FontStyle.italic,
                  letterSpacing: -0.3 * u,
                  color: t.background,
                ),
              ),
              Padding(
                padding: EdgeInsets.only(left: 1.5 * u, bottom: 1.5 * u),
                child: Container(
                  width: 3.6 * u,
                  height: 3.6 * u,
                  decoration: const BoxDecoration(
                    color: cursor,
                    shape: BoxShape.circle,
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
