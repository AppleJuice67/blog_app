import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';


/// Displays a compact uppercase section label.
class BugleEyebrow extends StatelessWidget {
  const BugleEyebrow(this.text, {this.color, super.key});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: context.t.eyebrow.copyWith(
        color: color ?? context.t.accent,
      ),
    );
  }
}
