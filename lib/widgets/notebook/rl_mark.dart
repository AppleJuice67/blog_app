import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// The RL Notes logo mark: a rounded ink square holding a serif "RL", with a
/// small indigo bar underneath, like a text cursor waiting for the next line.
/// Everything scales from [size], so one widget serves the nav bar, footer
/// and larger lockups.
class RlMark extends StatelessWidget {
  const RlMark({this.size = 32, super.key});

  final double size;

  /// The bar colour; light enough to read on the dark square.
  static const Color cursor = Color(0xFF8E9BFF);

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final u = size / 32;
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.ink,
          borderRadius: BorderRadius.circular(10 * u),
        ),
        child: Stack(
          children: [
            Align(
              alignment: const Alignment(0, -0.28),
              child: Text(
                'RL',
                style: t.headline.copyWith(
                  fontSize: 15 * u,
                  height: 1,
                  letterSpacing: -0.4 * u,
                  color: Colors.white,
                ),
              ),
            ),
            Positioned(
              left: 8 * u,
              bottom: 6.5 * u,
              child: Container(
                width: 16 * u,
                height: 3 * u,
                decoration: BoxDecoration(
                  color: cursor,
                  borderRadius: BorderRadius.circular(1.5 * u),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
