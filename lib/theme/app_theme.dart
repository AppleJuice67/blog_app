import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

/// Identifies one of the two visual themes.
enum AppThemeId {
  bugle,
  notebook;

  /// Safe lookup for a stored value; unknown values fall back to the default (Notebook).
  static AppThemeId fromName(String? name) {
    for (final id in AppThemeId.values) {
      if (id.name == name) return id;
    }
    return AppThemeId.notebook;
  }
}

/// Every visual decision in one place. Widgets read tokens from here
/// (`context.t.ink`) and never hard-code a theme's values.
///
/// Two instances exist: [AppTheme.bugle] (the original newspaper look,
/// unchanged) and [AppTheme.notebook] (clean and modern).
@immutable
class AppTheme extends ThemeExtension<AppTheme> {
  const AppTheme({
    required this.id,
    required this.night,
    required this.onAccent,
    required this.background,
    required this.surface,
    required this.ink,
    required this.inkSoft,
    required this.muted,
    required this.accent,
    required this.accentDark,
    required this.link,
    required this.accentSoft,
    required this.warm,
    required this.hairline,
    required this.fieldBorder,
    required this.success,
    required this.error,
    required this.errorBackground,
    required this.viewerBackground,
    required this.display,
    required this.headline,
    required this.eyebrow,
    required this.bodyLarge,
    required this.body,
    required this.caption,
    required this.button,
    required this.borderWidth,
    required this.borderColor,
    required this.radiusButton,
    required this.radiusCard,
    required this.radiusFeatured,
    required this.radiusChip,
    required this.cardShadow,
    required this.copy,
  });

  final AppThemeId id;

  /// True for the dark (night) version of the theme.
  final bool night;

  /// Text and icons placed on [accent] (buttons, selected chips).
  final Color onAccent;

  // ---- Colors
  final Color background;
  final Color surface;
  final Color ink;

  /// Slightly softer ink used for running text.
  final Color inkSoft;
  final Color muted;

  /// Brand colour: primary buttons, selected states.
  final Color accent;
  final Color accentDark;

  /// Colour of text links and "read more" calls to action.
  final Color link;
  final Color accentSoft;

  /// Rare secondary accent.
  final Color warm;
  final Color hairline;
  final Color fieldBorder;
  final Color success;
  final Color error;
  final Color errorBackground;
  final Color viewerBackground;

  // ---- Type
  final TextStyle display;
  final TextStyle headline;
  final TextStyle eyebrow;
  final TextStyle bodyLarge;
  final TextStyle body;
  final TextStyle caption;
  final TextStyle button;

  // ---- Shape
  final double borderWidth;
  final Color borderColor;
  final double radiusButton;
  final double radiusCard;
  final double radiusFeatured;
  final double radiusChip;
  final List<BoxShadow> cardShadow;

  // ---- Wording
  final AppCopy copy;

  bool get isBugle => id == AppThemeId.bugle;
  bool get isNotebook => id == AppThemeId.notebook;

  /// The original Daily Bugle look. Values come from [AppColors] and
  /// [AppTextStyles], so nothing changes visually.
  static final AppTheme bugle = _buildBugle(night: false);
  static final AppTheme bugleNight = _buildBugle(night: true);

  static AppTheme _buildBugle({required bool night}) {
    // Night edition: the paper printed in reverse. Light values are the
    // original Bugle colours, unchanged.
    final ink = night ? const Color(0xFFEDE6D3) : AppColors.ink;
    final inkSoft = night ? const Color(0xFFD8D1BF) : AppColors.inkSoft;
    final muted = night ? const Color(0xFFA39D8E) : AppColors.mutedText;
    final accent = night ? const Color(0xFFE5574B) : AppColors.spideyRed;

    return AppTheme(
      id: AppThemeId.bugle,
      night: night,
      onAccent: night ? const Color(0xFF121110) : Colors.white,
      background: night ? const Color(0xFF121110) : AppColors.newsprint,
      surface: night ? const Color(0xFF1B1A18) : AppColors.paper,
      ink: ink,
      inkSoft: inkSoft,
      muted: muted,
      accent: accent,
      accentDark: night ? const Color(0xFFC0392B) : AppColors.spideyRedDark,
      link: night ? const Color(0xFF6FB1E6) : AppColors.linkBlue,
      accentSoft: night ? const Color(0xFF3A1E1B) : const Color(0xFFF6E3E0),
      warm: night ? const Color(0xFF5AA9E6) : AppColors.spideyBlue,
      hairline: night ? const Color(0x2EEDE6D3) : AppColors.hairline,
      fieldBorder: ink,
      success: night ? const Color(0xFF4CC38A) : const Color(0xFF1B7F4B),
      error: night ? const Color(0xFFFF8A80) : AppColors.spideyRedDark,
      errorBackground: night ? const Color(0xFF3A1F1D) : const Color(0xFFFCEAE8),
      viewerBackground: night ? Colors.black : AppColors.ink,
      display: AppTextStyles.display.copyWith(color: ink),
      headline: AppTextStyles.headline.copyWith(color: ink),
      eyebrow: AppTextStyles.eyebrow.copyWith(color: accent),
      bodyLarge: AppTextStyles.bodyLarge.copyWith(color: inkSoft),
      body: AppTextStyles.body.copyWith(color: inkSoft),
      caption: AppTextStyles.caption.copyWith(color: muted),
      button: AppTextStyles.button,
      borderWidth: 2,
      borderColor: ink,
      radiusButton: 8,
      radiusCard: 0,
      radiusFeatured: 0,
      radiusChip: 0,
      cardShadow: [BoxShadow(color: ink, offset: const Offset(4, 4))],
      copy: AppCopy.bugle,
    );
  }

  /// The clean, modern "Notebook" look.
  static final AppTheme notebook = _buildNotebook(night: false);
  static final AppTheme notebookNight = _buildNotebook(night: true);

  static AppTheme _buildNotebook({required bool night}) {
    final ink = night ? const Color(0xFFECE9E1) : const Color(0xFF15171C);
    final muted = night ? const Color(0xFF9AA0AC) : const Color(0xFF5B6270);
    final accent = night ? const Color(0xFF93A0FF) : const Color(0xFF3A4BDB);
    final shadow = night ? const Color(0x66000000) : const Color(0x0F15171C);

    TextStyle serif(double size, FontWeight weight, {double? height, double? spacing}) =>
        GoogleFonts.sourceSerif4(
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: spacing,
          color: ink,
        );
    TextStyle sans(double size, FontWeight weight, {double? height, double? spacing, Color? color}) =>
        GoogleFonts.inter(
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: spacing,
          color: color ?? ink,
        );

    return AppTheme(
      id: AppThemeId.notebook,
      night: night,
      onAccent: night ? const Color(0xFF14161B) : Colors.white,
      background: night ? const Color(0xFF14161B) : const Color(0xFFFAF9F6),
      surface: night ? const Color(0xFF1C1F26) : Colors.white,
      ink: ink,
      inkSoft: ink,
      muted: muted,
      accent: accent,
      accentDark: night ? const Color(0xFFB4BEFF) : const Color(0xFF2B39B5),
      link: accent,
      accentSoft: night ? const Color(0xFF262B4D) : const Color(0xFFECEEFD),
      warm: night ? const Color(0xFFF0925C) : const Color(0xFFC4541F),
      hairline: night ? const Color(0xFF2B2F38) : const Color(0xFFE7E4DC),
      fieldBorder: night ? const Color(0xFF3A3F4B) : const Color(0xFFCFCBBF),
      success: night ? const Color(0xFF4CC38A) : const Color(0xFF1B7F4B),
      error: night ? const Color(0xFFFF8A80) : const Color(0xFFB42318),
      errorBackground: night ? const Color(0xFF3A1F1D) : const Color(0xFFFEF3F2),
      viewerBackground: night ? const Color(0xFF0A0B0E) : const Color(0xFF0F1115),
      display: serif(68, FontWeight.w700, height: 1.05, spacing: -0.025 * 68),
      headline: serif(30, FontWeight.w700, height: 1.2),
      eyebrow: sans(12, FontWeight.w600, spacing: 0.08 * 12, color: accent),
      bodyLarge: serif(20, FontWeight.w400, height: 1.75),
      body: sans(16, FontWeight.w400, height: 1.55),
      caption: sans(14, FontWeight.w400, color: muted),
      button: sans(15, FontWeight.w600),
      borderWidth: 1,
      borderColor: night ? const Color(0xFF2B2F38) : const Color(0xFFE7E4DC),
      radiusButton: 12,
      radiusCard: 18,
      radiusFeatured: 22,
      radiusChip: 999,
      cardShadow: [
        BoxShadow(color: shadow, blurRadius: 2, offset: const Offset(0, 1)),
        BoxShadow(color: shadow, blurRadius: 24, offset: const Offset(0, 8)),
      ],
      copy: AppCopy.notebook,
    );
  }

  static AppTheme of(AppThemeId id, {bool night = false}) =>
      id == AppThemeId.notebook
      ? (night ? notebookNight : notebook)
      : (night ? bugleNight : bugle);

  /// Material theme derived from these tokens, so stock widgets (app bars,
  /// snack bars, dialogs) match the active look.
  ThemeData get materialTheme {
    if (isBugle) return _bugleMaterialTheme();
    final scheme = ColorScheme.fromSeed(
      brightness: night ? Brightness.dark : Brightness.light,
      seedColor: accent,
      primary: accent,
      secondary: warm,
      surface: background,
      onSurface: ink,
      error: error,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: GoogleFonts.interTextTheme(
        ThemeData(brightness: night ? Brightness.dark : Brightness.light).textTheme,
      ).apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      dividerColor: hairline,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: headline.copyWith(fontSize: 22),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: BorderSide(color: hairline),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          minimumSize: const Size(44, 44),
          textStyle: button,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: sansLight(),
        behavior: SnackBarBehavior.floating,
      ),
      extensions: [this],
    );
  }

  TextStyle sansLight() =>
      GoogleFonts.inter(fontSize: 14, color: night ? background : Colors.white);

  // The Bugle's Material theme, moved here from main.dart unchanged.
  ThemeData _bugleMaterialTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        brightness: night ? Brightness.dark : Brightness.light,
        seedColor: AppColors.spideyRed,
        primary: accent,
        secondary: warm,
        surface: background,
        onSurface: ink,
      ),
      scaffoldBackgroundColor: background,
      textTheme: TextTheme(
        displayLarge: GoogleFonts.bebasNeue(
          fontSize: 48,
          fontWeight: FontWeight.bold,
          color: ink,
          letterSpacing: 1.2,
        ),
        displayMedium: GoogleFonts.bebasNeue(
          fontSize: 36,
          fontWeight: FontWeight.bold,
          color: ink,
        ),
        titleLarge: GoogleFonts.bebasNeue(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: ink,
          letterSpacing: 0.5,
        ),
        bodyLarge: GoogleFonts.playfairDisplay(
          fontSize: 18,
          height: 1.5,
          color: inkSoft,
        ),
        bodyMedium: GoogleFonts.playfairDisplay(
          fontSize: 16,
          height: 1.4,
          color: inkSoft,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: accent,
        foregroundColor: onAccent,
        centerTitle: true,
        elevation: 4,
        shadowColor: inkSoft,
        titleTextStyle: GoogleFonts.bebasNeue(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: onAccent,
          letterSpacing: 1.0,
        ),
        iconTheme: IconThemeData(color: onAccent),
        actionsIconTheme: IconThemeData(color: onAccent),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 4,
        shadowColor: ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: BorderSide(color: ink, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          elevation: 6,
          shadowColor: ink,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: ink, width: 2),
          ),
          textStyle: GoogleFonts.bebasNeue(fontSize: 18, letterSpacing: 1.5),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: onAccent,
          textStyle: GoogleFonts.bebasNeue(fontSize: 18, letterSpacing: 1),
        ),
      ),
      extensions: [this],
    );
  }

  @override
  AppTheme copyWith({Color? accent, Color? background}) {
    return AppTheme(
      id: id,
      night: night,
      onAccent: onAccent,
      background: background ?? this.background,
      surface: surface,
      ink: ink,
      inkSoft: inkSoft,
      muted: muted,
      accent: accent ?? this.accent,
      accentDark: accentDark,
      link: link,
      accentSoft: accentSoft,
      warm: warm,
      hairline: hairline,
      fieldBorder: fieldBorder,
      success: success,
      error: error,
      errorBackground: errorBackground,
      viewerBackground: viewerBackground,
      display: display,
      headline: headline,
      eyebrow: eyebrow,
      bodyLarge: bodyLarge,
      body: body,
      caption: caption,
      button: button,
      borderWidth: borderWidth,
      borderColor: borderColor,
      radiusButton: radiusButton,
      radiusCard: radiusCard,
      radiusFeatured: radiusFeatured,
      radiusChip: radiusChip,
      cardShadow: cardShadow,
      copy: copy,
    );
  }

  /// Themes switch instantly, so blending just snaps to the nearer one.
  @override
  AppTheme lerp(ThemeExtension<AppTheme>? other, double t) {
    if (other is! AppTheme) return this;
    return t < 0.5 ? this : other;
  }
}

/// The words each theme uses for the same UI slots.
@immutable
class AppCopy {
  const AppCopy({
    required this.brand,
    required this.navFeed,
    required this.heroKicker,
    required this.heroHeadline,
    required this.heroAccent,
    required this.heroBody,
    required this.searchHint,
    required this.featuredLabel,
    required this.storyCta,
    required this.sectionHeading,
    required this.emptyTitle,
    required this.emptyBody,
    required this.footerTagline,
    required this.loginTitle,
    required this.loginError,
    required this.notFoundTitle,
    required this.privateDeskTitle,
    required this.backLink,
    required this.selectorLabel,
  });

  final String brand;
  final String navFeed;
  final String heroKicker;
  final String heroHeadline;
  /// Second half of the headline, shown in the accent colour (Notebook).
  final String heroAccent;
  final String heroBody;
  final String searchHint;
  final String featuredLabel;
  final String storyCta;
  final String sectionHeading;
  final String emptyTitle;
  final String emptyBody;
  final String footerTagline;
  final String loginTitle;
  final String loginError;
  final String notFoundTitle;
  final String privateDeskTitle;
  final String backLink;
  final String selectorLabel;

  /// "Photo 1 of 3" caption for the gallery; capitalisation follows the theme.
  static String photoCaptionBugle(int n, int total) => 'PHOTO $n OF $total';
  static String photoCaptionNotebook(int n, int total) => 'Photo $n of $total';

  static const AppCopy bugle = AppCopy(
    brand: 'Daily Bugle.',
    navFeed: 'Latest stories',
    heroKicker: 'The Independent Edition',
    heroHeadline: 'Stay curious. Read beyond the headline.',
    heroAccent: '',
    heroBody: '',
    searchHint: 'Search the archives...',
    featuredLabel: "Editor's pick",
    storyCta: 'Read the story',
    sectionHeading: 'Explore all stories',
    emptyTitle: 'No stories yet.',
    emptyBody: 'The first edition is on its way.',
    footerTagline: 'Personal updates, told like the morning paper.',
    loginTitle: 'Author login',
    loginError: 'That email or password is not right.',
    notFoundTitle: 'Page not found',
    privateDeskTitle: 'Private desk',
    backLink: 'Back to the front page',
    selectorLabel: 'Bugle',
  );

  static const AppCopy notebook = AppCopy(
    brand: 'RL Notes',
    navFeed: 'Stories',
    heroKicker: 'Personal journal',
    heroHeadline: 'The first draft is just you',
    heroAccent: 'telling yourself the story.',
    heroBody:
        'Every story here comes from my own work: the projects I am building, the career I am growing, and the ideas and perspectives I have picked up along the way.',
    searchHint: 'Search stories...',
    featuredLabel: "Editor's pick",
    storyCta: 'Read the story',
    sectionHeading: 'Latest stories',
    emptyTitle: 'No stories yet.',
    emptyBody: 'The first story is on its way. Check back soon.',
    footerTagline: 'My projects, career, ideas and perspectives.',
    loginTitle: 'Author login',
    loginError: 'That email or password is not right. Try again.',
    notFoundTitle: 'This page wandered off',
    privateDeskTitle: 'This is the private desk',
    backLink: 'Back to stories',
    selectorLabel: 'RL Notes',
  );
}

/// `context.t` gives the active theme's tokens.
extension AppThemeContext on BuildContext {
  AppTheme get t => Theme.of(this).extension<AppTheme>() ?? AppTheme.bugle;
}
