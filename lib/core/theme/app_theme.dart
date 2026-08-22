import 'package:flutter/material.dart';

/// Design tokens extracted from Figma design
/// Light mode: node-id=92-1679
/// Dark mode: node-id=92-1730

class AppColors {
  // Primary — TSI Sports Indonesia brand lime family.
  //
  // The logo lime [lime] (#BFE93F) is too light to read as TEXT on a white
  // background (~1.9:1), so the default accent pair here is a darkened lime
  // that passes contrast in both light and dark mode. Use [lime] only as a
  // FILL with [ink] on top — the way the logo itself pairs them.
  static const Color primary500 = Color(0xFF54800C);
  static const Color primary600 = Color(0xFF476D0A);

  // Brand lime straight from the logo (fills, hero CTAs, badges).
  static const Color lime = Color(0xFFBFE93F);
  static const Color limePressed = Color(0xFFA9D32A);

  // Near-black from the logo — the foreground for anything on [lime].
  static const Color ink = Color(0xFF0A0A0A);

  // Neutral — monochrome ramp (white → #C0C0C0 → #808080 → #404040 → black),
  // anchored to the TSI monochrome palette. Light mode stays white-dominant.
  static const Color neutral50 = Color(0xFFF7F7F7);
  static const Color neutral100 = Color(0xFFEFEFEF);
  static const Color neutral200 = Color(0xFFE0E0E0);
  static const Color neutral300 = Color(0xFFC0C0C0);
  static const Color neutral400 = Color(0xFFA0A0A0);
  static const Color neutral500 = Color(0xFF808080);
  static const Color neutral600 = Color(0xFF606060);
  static const Color neutral700 = Color(0xFF404040);
  static const Color neutral800 = Color(0xFF262626);
  static const Color neutral900 = Color(0xFF0A0A0A);

  // Status — folded into the brand lime family: the theme is monochrome plus
  // a single lime accent, so success states reuse darkened limes that keep
  // their original foreground pairings readable.
  static const Color successGreen = Color(0xFF476D0A);
  static const Color success50 = Color(0xFFF5FAE1);
  static const Color success500 = Color(0xFFA9D32A);
  static const Color success700 = Color(0xFF3F610A);

  // Process / action links — same accent family (dual-mode readable).
  static const Color process600 = Color(0xFF54800C);
  static const Color process700 = Color(0xFF476D0A);

  // Static
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
}

class AppTextStyles {
  /// Text-2: Roboto 500, 20px (auth heading)
  static TextStyle text2(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w500,
      fontSize: 20,
      height: 1.17,
      color: isDark ? AppColors.neutral200 : AppColors.neutral800,
    );
  }

  /// Text-3: Roboto 600, 18px (section headers)
  static TextStyle text3(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w600,
      fontSize: 18,
      height: 1.17,
      color: isDark ? AppColors.neutral200 : AppColors.neutral900,
    );
  }

  /// Text-5: Roboto 400, 14px (body text)
  static TextStyle text5(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w400,
      fontSize: 14,
      height: 1.17,
      color: isDark ? AppColors.neutral200 : AppColors.neutral800,
    );
  }

  /// Text-5 for dark mode category labels (semibold in dark)
  static TextStyle text5Category(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontFamily: 'Roboto',
      fontWeight: isDark ? FontWeight.w600 : FontWeight.w400,
      fontSize: 14,
      height: 1.17,
      color: isDark ? AppColors.neutral200 : AppColors.neutral800,
    );
  }

  /// Text-6: Roboto 400, 12px (small text)
  static TextStyle text6(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w400,
      fontSize: 12,
      height: 1.17,
      color: isDark ? AppColors.neutral300 : AppColors.neutral800,
    );
  }

  /// Price text: bold 18px
  static TextStyle priceText(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w600,
      fontSize: 18,
      height: 1.17,
      color: isDark ? AppColors.white : AppColors.neutral900,
    );
  }

  /// Strikethrough price
  static TextStyle originalPriceText(BuildContext context) {
    return const TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w400,
      fontSize: 14,
      height: 1.17,
      color: AppColors.neutral500,
      decoration: TextDecoration.lineThrough,
    );
  }

  /// Discount text
  static TextStyle discountText(BuildContext context) {
    return const TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w400,
      fontSize: 14,
      height: 1.17,
      color: AppColors.primary500,
    );
  }

  /// Text-1: Roboto 600, 24px (large price)
  static TextStyle text1(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w600,
      fontSize: 24,
      height: 1.17,
      color: isDark ? AppColors.neutral100 : AppColors.neutral900,
    );
  }

  /// Text-4: Roboto 600, 16px (section headers in product detail)
  static TextStyle text4(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w600,
      fontSize: 16,
      height: 1.17,
      color: isDark ? AppColors.neutral100 : AppColors.black,
    );
  }

  /// Body text with 1.5x line height for descriptions
  static TextStyle bodyText(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w400,
      fontSize: 14,
      height: 1.5,
      color: isDark ? AppColors.neutral300 : AppColors.neutral800,
    );
  }
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: AppColors.white,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary500,
        secondary: AppColors.primary600,
        surface: AppColors.white,
        onSurface: AppColors.neutral900,
        outline: AppColors.neutral200,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.neutral900,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.neutral50,
        selectedItemColor: AppColors.primary500,
        unselectedItemColor: AppColors.neutral800,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        unselectedLabelStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerColor: AppColors.neutral100,
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: AppColors.neutral900,
      colorScheme: const ColorScheme.dark(
        // Bright brand lime pops on dark surfaces (Material pairs it with a
        // dark onPrimary by default).
        primary: AppColors.lime,
        secondary: AppColors.primary600,
        surface: AppColors.neutral900,
        onSurface: AppColors.neutral200,
        outline: AppColors.neutral800,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.neutral900,
        foregroundColor: AppColors.neutral200,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.neutral800,
        selectedItemColor: AppColors.primary500,
        unselectedItemColor: AppColors.neutral300,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        unselectedLabelStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.neutral800,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerColor: AppColors.neutral800,
    );
  }
}
