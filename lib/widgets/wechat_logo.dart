import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import '../utils/app_colors.dart';

/// Connected cursive `Convo` brand wordmark using Pacifico.
class ConvoWordmark extends StatelessWidget {
  final Color? color;
  final double fontSize;

  const ConvoWordmark({
    super.key,
    this.color,
    this.fontSize = 28,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.onSurface;
    return Text(
      'Convo',
      style: GoogleFonts.pacifico(
        color: effectiveColor,
        fontSize: fontSize,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.4,
        height: 1.15,
      ),
    );
  }
}

/// Convo brand badge and wordmark with a cursive/script capital `C`
/// and modern typography for `onvo`.
class ConvoLogo extends StatelessWidget {
  final double size;
  final bool showTitle;
  final bool showSubtitle;
  final bool lightOnDark;

  const ConvoLogo({
    super.key,
    this.size = 56,
    this.showTitle = true,
    this.showSubtitle = false,
    this.lightOnDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badgeColor = lightOnDark ? AppColors.pureWhite : AppColors.primaryGreen;
    final iconColor = lightOnDark ? AppColors.primaryGreen : AppColors.pureWhite;
    final titleColor =
        lightOnDark ? AppColors.pureWhite : theme.colorScheme.onSurface;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: lightOnDark
                ? null
                : const LinearGradient(
                    colors: [AppColors.electricViolet, AppColors.cyanAccent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            color: lightOnDark ? badgeColor : null,
            borderRadius: BorderRadius.circular(size * 0.28),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryGreen.withValues(alpha: 0.24),
                blurRadius: size * 0.3,
                offset: Offset(0, size * 0.1),
              ),
            ],
          ),
          child: Center(
            child: Text(
              'C',
              style: TextStyle(
                color: iconColor,
                fontSize: size * 0.62,
                fontFamily: 'serif',
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w700,
                height: 1.0,
              ),
            ),
          ),
        ),
        if (showTitle) ...[
          SizedBox(height: size * 0.2),
          ConvoWordmark(
            color: titleColor,
            fontSize: 32,
          ),
        ],
        if (showSubtitle) ...[
          const SizedBox(height: 6),
          Text(
            'Real-time messaging across Android & Web',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: lightOnDark
                  ? AppColors.pureWhite.withValues(alpha: 0.85)
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
