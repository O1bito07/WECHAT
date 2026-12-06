import 'package:material_ui/material_ui.dart';
import '../utils/app_colors.dart';
import '../widgets/custom_button.dart';
import '../widgets/wechat_logo.dart';

/// Onboarding landing screen with WECHAT branding and Login / Register actions.
class WelcomeScreen extends StatelessWidget {
  static const String routeName = '/welcome';

  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isWide = MediaQuery.of(context).size.width >= 760;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isWide ? 880 : 440),
              child: isWide
                  ? Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(36),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.primaryLightBlue,
                                  AppColors.primaryBlue,
                                  AppColors.primaryDarkBlue,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                WechatLogo(
                                  size: 84,
                                  showTitle: true,
                                  showSubtitle: true,
                                  lightOnDark: true,
                                ),
                                SizedBox(height: 24),
                                _FeatureHighlights(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 32),
                        Expanded(
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: _ActionPanel(theme: theme, showLogo: false),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 32,
                        ),
                        child: _ActionPanel(theme: theme, showLogo: true),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionPanel extends StatelessWidget {
  final ThemeData theme;
  final bool showLogo;

  const _ActionPanel({required this.theme, required this.showLogo});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showLogo) ...[
          const Center(
            child: WechatLogo(
              size: 76,
              showTitle: true,
              showSubtitle: true,
            ),
          ),
          const SizedBox(height: 28),
        ] else ...[
          Text(
            'Welcome to WECHAT',
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
        ],
        Text(
          'Connect with classmates, friends, and teammates instantly with secure real-time messaging.',
          textAlign: showLogo ? TextAlign.center : TextAlign.start,
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
        ),
        const SizedBox(height: 28),
        CustomButton(
          label: 'Login',
          icon: Icons.login_rounded,
          onPressed: () => Navigator.of(context).pushNamed('/login'),
        ),
        const SizedBox(height: 12),
        CustomButton(
          label: 'Register',
          icon: Icons.person_add_alt_1_rounded,
          outlined: true,
          onPressed: () => Navigator.of(context).pushNamed('/register'),
        ),
      ],
    );
  }
}

class _FeatureHighlights extends StatelessWidget {
  const _FeatureHighlights();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.bolt_rounded, 'Instant Cloud Firestore messaging'),
      (Icons.devices_rounded, 'Single codebase on Android & Web'),
      (Icons.verified_user_rounded, 'Protected by Firebase Auth & Rules'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items
          .map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(item.$1, color: AppColors.pureWhite, size: 19),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.$2,
                      style: TextStyle(
                        color: AppColors.pureWhite.withValues(alpha: 0.92),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
