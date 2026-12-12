import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'models/user_model.dart';
import 'screens/chat_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/user_search_screen.dart';
import 'screens/username_setup_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/firestore_service.dart';
import 'services/notification_service.dart';
import 'services/update_service.dart';
import 'utils/app_theme.dart';
import 'utils/theme_controller.dart';
import 'widgets/update_dialog.dart';
import 'widgets/wechat_logo.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  runApp(ConvoApp());
}

/// Root Convo application widget configuring theming, navigation, and auth state.
class ConvoApp extends StatelessWidget {
  final ThemeController themeController;
  final Widget? homeOverride;

  ConvoApp({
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
          navigatorKey: rootNavigatorKey,
          title: 'Convo',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeController.themeMode,
          home: homeOverride ?? _AuthGate(themeController: themeController),
          routes: {
            WelcomeScreen.routeName: (_) => const WelcomeScreen(),
            LoginScreen.routeName: (_) => const LoginScreen(),
            RegisterScreen.routeName: (_) => const RegisterScreen(),
            UsernameSetupScreen.routeName: (_) => const UsernameSetupScreen(),
            HomeScreen.routeName: (_) =>
                HomeScreen(themeController: themeController),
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

/// Listens to Firebase Authentication state, checks for app updates on startup,
/// and routes existing users without a `@username` to [UsernameSetupScreen].
class _AuthGate extends StatefulWidget {
  final ThemeController themeController;

  const _AuthGate({required this.themeController});

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _notificationsInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdates());
  }

  Future<void> _initNotificationsIfNeeded() async {
    if (_notificationsInitialized) return;
    _notificationsInitialized = true;
    NotificationService.instance.onNotificationTap = (senderId, chatId) async {
      final currentUid = FirebaseAuth.instance.currentUser?.uid;
      if (currentUid == null || senderId.isEmpty) return;
      final peer = await FirestoreService().getUserProfile(senderId);
      if (peer == null) return;
      rootNavigatorKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(currentUid: currentUid, peerUser: peer),
        ),
      );
    };
    await NotificationService.instance.initialize();
  }

  Future<void> _checkUpdates() async {
    final result = await UpdateService().checkForUpdate();
    if (!mounted) return;
    await showUpdateDialogIfNeeded(context: context, result: result);
  }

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
                  ConvoLogo(size: 72, showTitle: true),
                  SizedBox(height: 24),
                  CircularProgressIndicator(),
                ],
              ),
            ),
          );
        }

        final authUser = snapshot.data;
        if (authUser == null) {
          _notificationsInitialized = false;
          return const WelcomeScreen();
        }

        _initNotificationsIfNeeded();

        return StreamBuilder<UserModel?>(
          stream: FirestoreService().streamUserProfile(authUser.uid),
          builder: (context, profileSnap) {
            if (profileSnap.connectionState == ConnectionState.waiting &&
                !profileSnap.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final profile = profileSnap.data;
            if (profile != null && profile.username.trim().isEmpty) {
              return const UsernameSetupScreen();
            }

            return HomeScreen(themeController: widget.themeController);
          },
        );
      },
    );
  }
}
