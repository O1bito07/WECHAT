import 'package:material_ui/material_ui.dart';

/// Brand and semantic color palette for WECHAT.
class AppColors {
  AppColors._();

  // Brand Primary & Secondary (Blue & White)
  static const Color primaryBlue = Color(0xFF1A73E8);
  static const Color primaryDarkBlue = Color(0xFF0D47A1);
  static const Color primaryLightBlue = Color(0xFF4F9BFF);
  static const Color accentSkyBlue = Color(0xFFE8F1FD);
  static const Color pureWhite = Color(0xFFFFFFFF);

  // Light Mode Surfaces
  static const Color lightBackground = Color(0xFFF6F9FF);
  static const Color lightSurface = pureWhite;
  static const Color lightSurfaceVariant = Color(0xFFEEF4FF);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);
  static const Color lightBorder = Color(0xFFDCE6F7);

  // Dark Mode Surfaces
  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF131D31);
  static const Color darkSurfaceVariant = Color(0xFF1C2942);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkBorder = Color(0xFF253553);

  // Chat Bubbles
  static const Color sentBubbleLight = primaryBlue;
  static const Color receivedBubbleLight = pureWhite;
  static const Color sentBubbleDark = Color(0xFF2563EB);
  static const Color receivedBubbleDark = Color(0xFF1E293B);

  // Semantic Status
  static const Color successGreen = Color(0xFF16A34A);
  static const Color errorRed = Color(0xFFDC2626);
  static const Color warningAmber = Color(0xFFD97706);

  // Deterministic avatar accent colors for users without a profile photo.
  static const List<Color> avatarPalette = [
    Color(0xFF1A73E8),
    Color(0xFF0284C7),
    Color(0xFF2563EB),
    Color(0xFF0D9488),
    Color(0xFF4F46E5),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFFEA580C),
  ];

  static Color avatarColorFor(String seed) {
    if (seed.isEmpty) return primaryBlue;
    var hash = 0;
    for (final code in seed.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return avatarPalette[hash % avatarPalette.length];
  }
}
