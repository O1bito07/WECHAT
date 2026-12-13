import 'package:material_ui/material_ui.dart';

/// Brand and semantic color palette for Convo (Midnight Navy, Electric Violet & Cyan).
class AppColors {
  AppColors._();

  // Convo Brand Palette
  static const Color midnightNavy = Color(0xFF0B1220);
  static const Color deepSlate = Color(0xFF111C2C);
  static const Color slateBlue = Color(0xFF1B293B);
  static const Color electricViolet = Color(0xFF7957FF);
  static const Color deepViolet = Color(0xFF5E3CE8);
  static const Color cyanAccent = Color(0xFF32C5E8);
  static const Color softWhite = Color(0xFFF5F7FF);
  static const Color mutedBlueGrey = Color(0xFF9AA9BC);
  static const Color pureWhite = Color(0xFFFFFFFF);

  // Semantic Aliases
  static const Color primaryViolet = electricViolet;
  static const Color primaryGreen = electricViolet; // Alias for legacy callers
  static const Color accentGreen = cyanAccent;
  static const Color accentMint = Color(0xFF231D4B);

  // Dark Mode Surfaces (Default Convo Theme)
  static const Color darkBackground = midnightNavy;
  static const Color darkSurface = deepSlate;
  static const Color darkSurfaceVariant = slateBlue;
  static const Color darkTextPrimary = softWhite;
  static const Color darkTextSecondary = mutedBlueGrey;
  static const Color darkBorder = Color(0xFF243449);

  // Light Mode Surfaces (Optional in Settings)
  static const Color lightBackground = Color(0xFFF4F6FC);
  static const Color lightSurface = pureWhite;
  static const Color lightSurfaceVariant = Color(0xFFEAEFF8);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);
  static const Color lightBorder = Color(0xFFDCE3F0);

  // Chat Canvas & Bubbles
  static const Color chatCanvasDark = midnightNavy;
  static const Color chatCanvasLight = Color(0xFFF1F4FA);
  static const Color sentBubbleDark = electricViolet;
  static const Color receivedBubbleDark = slateBlue;
  static const Color sentBubbleLight = electricViolet;
  static const Color receivedBubbleLight = pureWhite;

  // Semantic Status
  static const Color successGreen = Color(0xFF22C55E);
  static const Color errorRed = Color(0xFFEF4444);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color onlineCyan = cyanAccent;

  // Deterministic avatar accent colors
  static const List<Color> avatarPalette = [
    electricViolet,
    Color(0xFF5E3CE8),
    Color(0xFF0284C7),
    cyanAccent,
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF0EA5E9),
    Color(0xFF6366F1),
  ];

  static Color avatarColorFor(String seed) {
    if (seed.isEmpty) return electricViolet;
    var hash = 0;
    for (final code in seed.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return avatarPalette[hash % avatarPalette.length];
  }
}
