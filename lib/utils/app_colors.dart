import 'package:material_ui/material_ui.dart';

/// Brand and semantic color palette for WECHAT (WhatsApp-inspired green & white).
class AppColors {
  AppColors._();

  // Brand Primary & Secondary
  static const Color primaryGreen = Color(0xFF008069);
  static const Color primaryDarkGreen = Color(0xFF006352);
  static const Color accentGreen = Color(0xFF00A884);
  static const Color accentMint = Color(0xFFE7F8F3);
  static const Color pureWhite = Color(0xFFFFFFFF);

  // Light Mode Surfaces
  static const Color lightBackground = Color(0xFFF7F8FA);
  static const Color lightSurface = pureWhite;
  static const Color lightSurfaceVariant = Color(0xFFF0F2F5);
  static const Color lightTextPrimary = Color(0xFF111B21);
  static const Color lightTextSecondary = Color(0xFF667781);
  static const Color lightBorder = Color(0xFFE9EDEF);

  // Dark Mode Surfaces
  static const Color darkBackground = Color(0xFF0B141A);
  static const Color darkSurface = Color(0xFF111B21);
  static const Color darkSurfaceVariant = Color(0xFF202C33);
  static const Color darkTextPrimary = Color(0xFFE9EDEF);
  static const Color darkTextSecondary = Color(0xFF8696A0);
  static const Color darkBorder = Color(0xFF222E35);

  // Chat Canvas & Bubbles
  static const Color chatCanvasLight = Color(0xFFEFEAE2);
  static const Color chatCanvasDark = Color(0xFF0B141A);
  static const Color sentBubbleLight = Color(0xFFD9FDD3);
  static const Color receivedBubbleLight = pureWhite;
  static const Color sentBubbleDark = Color(0xFF005C4B);
  static const Color receivedBubbleDark = Color(0xFF202C33);

  // Semantic Status
  static const Color successGreen = Color(0xFF16A34A);
  static const Color errorRed = Color(0xFFDC2626);
  static const Color warningAmber = Color(0xFFD97706);
  static const Color onlineGreen = Color(0xFF25D366);

  // Deterministic avatar accent colors for users without a profile photo.
  static const List<Color> avatarPalette = [
    Color(0xFF008069),
    Color(0xFF00A884),
    Color(0xFF0284C7),
    Color(0xFF0D9488),
    Color(0xFF4F46E5),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFFEA580C),
  ];

  static Color avatarColorFor(String seed) {
    if (seed.isEmpty) return primaryGreen;
    var hash = 0;
    for (final code in seed.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return avatarPalette[hash % avatarPalette.length];
  }
}
