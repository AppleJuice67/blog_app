import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Shared typography styles for The Daily Bugle.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle get display => GoogleFonts.bebasNeue(
    fontSize: 48,
    fontWeight: FontWeight.bold,
    letterSpacing: 1.2,
    color: AppColors.ink,
  );

  static TextStyle get headline => GoogleFonts.bebasNeue(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    letterSpacing: 0.5,
    color: AppColors.ink,
  );

  static TextStyle get eyebrow => GoogleFonts.bebasNeue(
    fontSize: 14,
    letterSpacing: 2,
    color: AppColors.spideyRed,
  );

  static TextStyle get bodyLarge => GoogleFonts.playfairDisplay(
    fontSize: 18,
    height: 1.5,
    color: AppColors.inkSoft,
  );

  static TextStyle get body => GoogleFonts.playfairDisplay(
    fontSize: 16,
    height: 1.4,
    color: AppColors.inkSoft,
  );

  static TextStyle get caption =>
      GoogleFonts.playfairDisplay(fontSize: 12, color: AppColors.mutedText);

  static TextStyle get button =>
      GoogleFonts.bebasNeue(fontSize: 18, letterSpacing: 1.5);
}
