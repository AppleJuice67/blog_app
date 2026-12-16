import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Separates content with a subtle line and web motif.
class BugleWebDivider extends StatelessWidget {
  const BugleWebDivider({this.color = AppColors.hairline, super.key});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 16,
      child: CustomPaint(painter: _BugleWebDividerPainter(color)),
    );
  }
}

/// Paints the divider line and its small central web.
class _BugleWebDividerPainter extends CustomPainter {
  const _BugleWebDividerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final center = Offset(size.width / 2, size.height / 2);

    canvas.drawLine(Offset(0, center.dy), Offset(size.width, center.dy), paint);
    for (final offset in const [
      Offset(-5, -5),
      Offset(0, -6),
      Offset(5, -5),
      Offset(-5, 5),
      Offset(0, 6),
      Offset(5, 5),
    ]) {
      canvas.drawLine(center, center + offset, paint);
    }
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 4),
      math.pi / 4,
      math.pi / 2,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _BugleWebDividerPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
