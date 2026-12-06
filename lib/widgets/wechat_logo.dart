import 'package:material_ui/material_ui.dart';
import '../utils/app_colors.dart';

/// WECHAT brand badge and wordmark used across Welcome, Auth, and Dashboard screens.
class WechatLogo extends StatelessWidget {
  final double size;
  final bool showTitle;
  final bool showSubtitle;
  final bool lightOnDark;

  const WechatLogo({
    super.key,
    this.size = 56,
    this.showTitle = true,
    this.showSubtitle = false,
    this.lightOnDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badgeColor = lightOnDark ? AppColors.pureWhite : AppColors.primaryBlue;
    final iconColor = lightOnDark ? AppColors.primaryBlue : AppColors.pureWhite;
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
                    colors: [AppColors.primaryLightBlue, AppColors.primaryBlue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            color: lightOnDark ? badgeColor : null,
            borderRadius: BorderRadius.circular(size * 0.28),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryBlue.withValues(alpha: 0.24),
                blurRadius: size * 0.3,
                offset: Offset(0, size * 0.1),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.chat_bubble_rounded,
                size: size * 0.56,
                color: iconColor,
              ),
              Positioned(
                top: size * 0.34,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Dot(color: badgeColor, size: size * 0.08),
                    SizedBox(width: size * 0.06),
                    _Dot(color: badgeColor, size: size * 0.08),
                    SizedBox(width: size * 0.06),
                    _Dot(color: badgeColor, size: size * 0.08),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (showTitle) ...[
          SizedBox(height: size * 0.22),
          Text(
            'WECHAT',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: titleColor,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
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

class _Dot extends StatelessWidget {
  final Color color;
  final double size;

  const _Dot({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
