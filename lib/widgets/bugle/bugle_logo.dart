import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';


/// Displays the Daily Bugle wordmark.
class BugleLogo extends StatelessWidget {
  const BugleLogo({this.size = 28, this.light = false, super.key});

  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Daily Bugle',
            style: GoogleFonts.bebasNeue(
              fontSize: size,
              color: light ? context.t.surface : context.t.ink,
            ),
          ),
          TextSpan(
            text: '.',
            style: GoogleFonts.bebasNeue(
              fontSize: size,
              color: context.t.accent,
            ),
          ),
        ],
      ),
    );
  }
}
