import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../services/auth_service.dart';
import '../utils/app_colors.dart';
import '../utils/theme_controller.dart';
import '../widgets/custom_button.dart';

/// Application settings screen supporting Light/Dark theme selection and logout.
class SettingsScreen extends StatelessWidget {
  static const String routeName = '/settings';

  final ThemeController themeController;

  const SettingsScreen({
    super.key,
    required this.themeController,
  });

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out of WECHAT?'),
        content: const Text('You will need to sign in again to access chats.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.errorRed),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout != true) return;
    await AuthService().signOut();
    if (context.mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: AnimatedBuilder(
              animation: themeController,
              builder: (context, _) {
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      'Appearance',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: RadioGroup<ThemeMode>(
                        groupValue: themeController.themeMode,
                        onChanged: (mode) {
                          if (mode != null) themeController.setThemeMode(mode);
                        },
                        child: const Column(
                          children: [
                            RadioListTile<ThemeMode>(
                              value: ThemeMode.light,
                              title: Text('Light Theme'),
                              subtitle: Text('Clean blue & white appearance'),
                              secondary: Icon(Icons.light_mode_outlined),
                            ),
                            Divider(height: 1),
                            RadioListTile<ThemeMode>(
                              value: ThemeMode.dark,
                              title: Text('Dark Theme'),
                              subtitle: Text('Low-glare midnight blue palette'),
                              secondary: Icon(Icons.dark_mode_outlined),
                            ),
                            Divider(height: 1),
                            RadioListTile<ThemeMode>(
                              value: ThemeMode.system,
                              title: Text('System Default'),
                              subtitle: Text('Match device theme automatically'),
                              secondary: Icon(Icons.brightness_auto_outlined),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Account',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.person_outline_rounded),
                            title: const Text('My Profile'),
                            subtitle: Text(currentUser?.email ?? 'Signed in'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context)
                                .pushNamed('/profile'),
                          ),
                          const Divider(height: 1),
                          const ListTile(
                            leading: Icon(Icons.security_rounded),
                            title: Text('Database Security'),
                            subtitle: Text(
                              'Protected by Firebase Auth & Firestore Rules',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'About',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Card(
                      child: ListTile(
                        leading: Icon(Icons.chat_bubble_outline_rounded),
                        title: Text('WECHAT'),
                        subtitle: Text(
                          'Cross-Platform Real-Time Chat (Android & Web) • v1.0.0',
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    CustomButton(
                      label: 'Logout',
                      icon: Icons.logout_rounded,
                      outlined: true,
                      onPressed: () => _confirmLogout(context),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
