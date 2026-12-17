import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/ai_health_service.dart';

Color riskColorFor(
  String level, {
  Brightness brightness = Brightness.light,
}) {
  final isDark = brightness == Brightness.dark;
  return switch (level) {
    DailyHealthAssessment.danger =>
      isDark ? const Color(0xFFF87171) : const Color(0xFFD32F2F),
    DailyHealthAssessment.caution =>
      isDark ? const Color(0xFFFBBF24) : const Color(0xFFF57C00),
    _ => isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32),
  };
}

class NafasColors extends ThemeExtension<NafasColors> {
  const NafasColors({
    required this.background,
    required this.surface,
    required this.border,
    required this.primary,
    required this.accent,
    required this.primarySoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.safe,
    required this.safeBg,
    required this.caution,
    required this.cautionBg,
    required this.danger,
    required this.dangerBg,
  });

  final Color background;
  final Color surface;
  final Color border;
  final Color primary;
  final Color accent;
  final Color primarySoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color safe;
  final Color safeBg;
  final Color caution;
  final Color cautionBg;
  final Color danger;
  final Color dangerBg;

  static const light = NafasColors(
    background: AppTheme.background,
    surface: AppTheme.card,
    border: AppTheme.border,
    primary: AppTheme.primary,
    accent: AppTheme.primary,
    primarySoft: AppTheme.primaryLight,
    textPrimary: AppTheme.textPrimary,
    textSecondary: AppTheme.textSecondary,
    safe: AppTheme.safeGreen,
    safeBg: AppTheme.safeBg,
    caution: AppTheme.cautionAmber,
    cautionBg: AppTheme.cautionBg,
    danger: AppTheme.dangerRed,
    dangerBg: AppTheme.dangerBg,
  );

  static const dark = NafasColors(
    background: AppTheme.darkBackground,
    surface: AppTheme.darkCard,
    border: AppTheme.darkBorder,
    primary: AppTheme.darkPrimary,
    accent: AppTheme.darkAccent,
    primarySoft: Color(0xFF163237),
    textPrimary: AppTheme.darkTextPrimary,
    textSecondary: AppTheme.darkTextSecondary,
    safe: Color(0xFF4ADE80),
    safeBg: Color(0xFF133322),
    caution: Color(0xFFFBBF24),
    cautionBg: Color(0xFF382811),
    danger: Color(0xFFF87171),
    dangerBg: Color(0xFF3A181A),
  );

  @override
  NafasColors copyWith({
    Color? background,
    Color? surface,
    Color? border,
    Color? primary,
    Color? accent,
    Color? primarySoft,
    Color? textPrimary,
    Color? textSecondary,
    Color? safe,
    Color? safeBg,
    Color? caution,
    Color? cautionBg,
    Color? danger,
    Color? dangerBg,
  }) {
    return NafasColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      border: border ?? this.border,
      primary: primary ?? this.primary,
      accent: accent ?? this.accent,
      primarySoft: primarySoft ?? this.primarySoft,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      safe: safe ?? this.safe,
      safeBg: safeBg ?? this.safeBg,
      caution: caution ?? this.caution,
      cautionBg: cautionBg ?? this.cautionBg,
      danger: danger ?? this.danger,
      dangerBg: dangerBg ?? this.dangerBg,
    );
  }

  @override
  NafasColors lerp(ThemeExtension<NafasColors>? other, double t) {
    if (other is! NafasColors) return this;
    return NafasColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      safe: Color.lerp(safe, other.safe, t)!,
      safeBg: Color.lerp(safeBg, other.safeBg, t)!,
      caution: Color.lerp(caution, other.caution, t)!,
      cautionBg: Color.lerp(cautionBg, other.cautionBg, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
    );
  }
}

extension NafasColorsContext on BuildContext {
  NafasColors get nafasColors =>
      Theme.of(this).extension<NafasColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? NafasColors.dark
          : NafasColors.light);
}

class AppTheme {
  AppTheme._();

  // Light palette
  static const Color primary = Color(0xFF0D7377);
  static const Color primaryLight = Color(0xFFE6F4F4);
  static const Color background = Color(0xFFF4F8F8);
  static const Color card = Colors.white;
  static const Color textPrimary = Color(0xFF142424);
  static const Color textSecondary = Color(0xFF647575);
  static const Color border = Color(0xFFE2ECEC);

  static const Color safeGreen = Color(0xFF2E7D32);
  static const Color safeBg = Color(0xFFDCFCE7);
  static const Color cautionAmber = Color(0xFFF57C00);
  static const Color cautionBg = Color(0xFFFEF3C7);
  static const Color dangerRed = Color(0xFFD32F2F);
  static const Color dangerBg = Color(0xFFFEE2E2);

  // Dark palette
  static const Color darkBackground = Color(0xFF0F171A);
  static const Color darkCard = Color(0xFF162226);
  static const Color darkBorder = Color(0xFF24363C);
  static const Color darkPrimary = Color(0xFF14919B);
  static const Color darkAccent = Color(0xFF2DD4BF);
  static const Color darkTextPrimary = Color(0xFFE6F1F1);
  static const Color darkTextSecondary = Color(0xFF94A3A8);

  static ThemeData get lightTheme {
    final baseTextTheme = GoogleFonts.cairoTextTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: background,
      cardColor: card,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
        primary: primary,
        surface: card,
      ),
      extensions: const [NafasColors.light],
      textTheme: baseTextTheme.apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    final baseTextTheme = GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      cardColor: darkCard,
      colorScheme: ColorScheme.fromSeed(
        seedColor: darkPrimary,
        brightness: Brightness.dark,
        primary: darkPrimary,
        secondary: darkAccent,
        surface: darkCard,
      ),
      extensions: const [NafasColors.dark],
      textTheme: baseTextTheme.apply(
        bodyColor: darkTextPrimary,
        displayColor: darkTextPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: darkBackground,
        foregroundColor: darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: darkTextPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: darkBorder),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: darkPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
