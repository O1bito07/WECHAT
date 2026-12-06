import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';
import '../utils/validators.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_textfield.dart';
import '../widgets/user_avatar.dart';

/// Displays and allows editing of the current user's profile and logout.
class ProfileScreen extends StatefulWidget {
  static const String routeName = '/profile';

  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _photoUrlController = TextEditingController();

  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  bool _isEditing = false;
  bool _isSaving = false;
  bool _controllersSynced = false;

  @override
  void dispose() {
    _nameController.dispose();
    _photoUrlController.dispose();
    super.dispose();
  }

  void _populateControllers(UserModel user) {
    if (_controllersSynced) return;
    _nameController.text = user.name;
    _photoUrlController.text = user.photoURL;
    _controllersSynced = true;
  }

  Future<void> _saveProfile(String uid) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      await _firestoreService.updateUserProfile(
        uid: uid,
        name: _nameController.text,
        photoURL: _photoUrlController.text,
      );
      if (!mounted) return;
      setState(() => _isEditing = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully.'),
            backgroundColor: AppColors.successGreen,
          ),
        );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Failed to update profile: $e'),
              backgroundColor: AppColors.errorRed,
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmLogout() async {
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
    await _authService.signOut();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;
    final theme = Theme.of(context);

    if (authUser == null) {
      return const Scaffold(
        body: Center(child: Text('No authenticated user.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (!_isEditing)
            IconButton(
              tooltip: 'Edit profile',
              onPressed: () => setState(() => _isEditing = true),
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<UserModel?>(
          stream: _firestoreService.streamUserProfile(authUser.uid),
          builder: (context, snapshot) {
            final user = snapshot.data ??
                UserModel(
                  uid: authUser.uid,
                  name: authUser.displayName ??
                      (authUser.email ?? 'User').split('@').first,
                  email: authUser.email ?? '',
                  photoURL: authUser.photoURL ?? '',
                );

            _populateControllers(user);

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              UserAvatar(
                                name: _isEditing
                                    ? _nameController.text
                                    : user.name,
                                photoUrl: _isEditing
                                    ? _photoUrlController.text
                                    : user.photoURL,
                                colorSeed: user.uid,
                                radius: 46,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                user.name,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                user.email,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium,
                              ),
                              if (user.createdAt != null) ...[
                                const SizedBox(height: 8),
                                Chip(
                                  avatar: const Icon(
                                    Icons.calendar_today_rounded,
                                    size: 14,
                                  ),
                                  label: Text(
                                    'Joined ${DateFormatter.formatDayHeader(user.createdAt!)}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_isEditing)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Edit Profile',
                                    style: theme.textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 16),
                                  CustomTextField(
                                    controller: _nameController,
                                    label: 'Full Name',
                                    prefixIcon: Icons.person_outline_rounded,
                                    validator: Validators.validateName,
                                    enabled: !_isSaving,
                                  ),
                                  const SizedBox(height: 14),
                                  CustomTextField(
                                    controller: _photoUrlController,
                                    label: 'Profile Picture URL (Optional)',
                                    hint: 'https://example.com/avatar.png',
                                    prefixIcon: Icons.image_outlined,
                                    keyboardType: TextInputType.url,
                                    textInputAction: TextInputAction.done,
                                    validator:
                                        Validators.validateOptionalPhotoUrl,
                                    enabled: !_isSaving,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Leave blank to use your auto-generated initials avatar.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: CustomButton(
                                          label: 'Cancel',
                                          outlined: true,
                                          onPressed: _isSaving
                                              ? null
                                              : () {
                                                  _nameController.text =
                                                      user.name;
                                                  _photoUrlController.text =
                                                      user.photoURL;
                                                  setState(
                                                    () => _isEditing = false,
                                                  );
                                                },
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: CustomButton(
                                          label: 'Save',
                                          icon: Icons.check_rounded,
                                          isLoading: _isSaving,
                                          onPressed: () =>
                                              _saveProfile(user.uid),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        Card(
                          child: Column(
                            children: [
                              ListTile(
                                leading: const Icon(Icons.edit_outlined),
                                title: const Text('Edit Profile'),
                                subtitle: const Text(
                                  'Update display name or profile picture URL',
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => setState(() => _isEditing = true),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                leading: const Icon(Icons.verified_user_outlined),
                                title: const Text('Account ID'),
                                subtitle: SelectableText(user.uid),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 20),
                      CustomButton(
                        label: 'Logout',
                        icon: Icons.logout_rounded,
                        outlined: true,
                        onPressed: _confirmLogout,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
