import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/user_search_screen.dart';
import 'screens/welcome_screen.dart';
import 'utils/app_theme.dart';
import 'utils/theme_controller.dart';
import 'widgets/wechat_logo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(WeChatApp());
}

/// Root WECHAT application widget configuring theming, navigation, and auth state.
class WeChatApp extends StatelessWidget {
  final ThemeController themeController;
  final Widget? homeOverride;

  WeChatApp({
    super.key,
    ThemeController? themeController,
    this.homeOverride,
  }) : themeController = themeController ?? ThemeController();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'WECHAT',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeController.themeMode,
          home: homeOverride ?? const _AuthGate(),
          routes: {
            WelcomeScreen.routeName: (_) => const WelcomeScreen(),
            LoginScreen.routeName: (_) => const LoginScreen(),
            RegisterScreen.routeName: (_) => const RegisterScreen(),
            HomeScreen.routeName: (_) => const HomeScreen(),
            UserSearchScreen.routeName: (_) => const UserSearchScreen(),
            ProfileScreen.routeName: (_) => const ProfileScreen(),
            SettingsScreen.routeName: (_) =>
                SettingsScreen(themeController: themeController),
          },
        );
      },
    );
  }
}

/// Listens to Firebase Authentication state to preserve sessions across restarts.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  WechatLogo(size: 72, showTitle: true),
                  SizedBox(height: 24),
                  CircularProgressIndicator(),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          return const HomeScreen();
        }

        return const WelcomeScreen();
      },
    );
  }
}
