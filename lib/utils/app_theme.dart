import 'package:flutter/material.dart';

class AppTheme {
  // Color Palette - Deep Space Dark Theme
  static const Color bgPrimary = Color(0xFF080C14);
  static const Color bgSecondary = Color(0xFF0D1320);
  static const Color bgCard = Color(0xFF111827);
  static const Color bgCardHover = Color(0xFF1A2333);

  static const Color accentPrimary = Color(0xFF6C63FF);
  static const Color accentSecondary = Color(0xFF00D4FF);
  static const Color accentGreen = Color(0xFF00E5A0);
  static const Color accentOrange = Color(0xFFFF6B35);

  static const Color textPrimary = Color(0xFFEEF2FF);
  static const Color textSecondary = Color(0xFF8B97B8);
  static const Color textMuted = Color(0xFF4A5568);

  static const Color borderColor = Color(0xFF1E2D45);
  static const Color borderGlow = Color(0xFF6C63FF);

  // Platform colors
  static const Color tiktokColor = Color(0xFFFF0050);
  static const Color instagramColor = Color(0xFFE1306C);
  static const Color facebookColor = Color(0xFF1877F2);
  static const Color twitterColor = Color(0xFF1DA1F2);
  static const Color vimeoColor = Color(0xFF1AB7EA);
  static const Color dailymotionColor = Color(0xFF0066DC);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgPrimary,
      colorScheme: const ColorScheme.dark(
        primary: accentPrimary,
        secondary: accentSecondary,
        surface: bgCard,
      ),
      fontFamily: 'SF Pro Display',
      appBarTheme: const AppBarTheme(
        backgroundColor: bgPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
      cardTheme: const CardThemeData(
        color: bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: accentPrimary, width: 1.5),
        ),
        hintStyle: const TextStyle(color: textMuted, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: bgSecondary,
        selectedItemColor: accentPrimary,
        unselectedItemColor: textMuted,
        elevation: 0,
      ),
    );
  }

  // Gradient helpers
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [accentPrimary, accentSecondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [bgCard, bgCardHover],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient platformGradient(String platform) {
    switch (platform.toLowerCase()) {
      case 'tiktok':
        return const LinearGradient(
            colors: [Color(0xFF010101), Color(0xFFFF0050)]);
      case 'instagram':
        return const LinearGradient(
            colors: [Color(0xFF833AB4), Color(0xFFE1306C)]);
      case 'facebook':
        return const LinearGradient(
            colors: [Color(0xFF0F5FD1), Color(0xFF1877F2)]);
      case 'twitter':
      case 'x':
        return const LinearGradient(
            colors: [Color(0xFF0D1117), Color(0xFF1DA1F2)]);
      case 'vimeo':
        return const LinearGradient(
            colors: [Color(0xFF00294D), Color(0xFF1AB7EA)]);
      default:
        return primaryGradient;
    }
  }
}
