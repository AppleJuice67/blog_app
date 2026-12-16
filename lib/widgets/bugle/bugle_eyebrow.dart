import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Displays a compact uppercase section label.
class BugleEyebrow extends StatelessWidget {
  const BugleEyebrow(this.text, {this.color, super.key});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppTextStyles.eyebrow.copyWith(
        color: color ?? AppColors.spideyRed,
      ),
    );
  }
}
