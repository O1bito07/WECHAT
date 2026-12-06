import 'dart:async';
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
import '../widgets/profile_photo_sheet.dart';
import '../widgets/user_avatar.dart';

/// Displays and allows editing of the current user's profile, `@username`,
/// profile photo (camera/gallery/remove), and logout.
class ProfileScreen extends StatefulWidget {
  static const String routeName = '/profile';

  final bool embedded;

  const ProfileScreen({super.key, this.embedded = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  bool _isEditingName = false;
  bool _isSavingName = false;
  bool _controllersSynced = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _populateControllers(UserModel user) {
    if (_controllersSynced) return;
    _nameController.text = user.name;
    _controllersSynced = true;
  }

  Future<void> _saveName(String uid) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSavingName = true);

    try {
      await _firestoreService.updateUserProfile(
        uid: uid,
        name: _nameController.text,
      );
      if (!mounted) return;
      setState(() => _isEditingName = false);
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
      if (mounted) setState(() => _isSavingName = false);
    }
  }

  Future<void> _showChangeUsernameDialog(UserModel user) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _ChangeUsernameDialog(
        uid: user.uid,
        currentUsername: user.username,
        firestoreService: _firestoreService,
      ),
    );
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

    final content = SafeArea(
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
                            GestureDetector(
                              onTap: () => showProfilePhotoOptions(
                                context: context,
                                uid: user.uid,
                                hasExistingPhoto:
                                    user.photoURL.trim().isNotEmpty,
                                firestoreService: _firestoreService,
                              ),
                              child: Stack(
                                children: [
                                  UserAvatar(
                                    name: user.name,
                                    photoUrl: user.photoURL,
                                    colorSeed: user.uid,
                                    radius: 50,
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: theme.colorScheme.surface,
                                          width: 2,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.camera_alt_rounded,
                                        size: 16,
                                        color: theme.colorScheme.onPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              user.name,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (user.formattedUsername.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                user.formattedUsername,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 4),
                            Text(
                              user.email,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium,
                            ),
                            if (user.createdAt != null) ...[
                              const SizedBox(height: 10),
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
                    if (_isEditingName)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Edit Display Name',
                                  style: theme.textTheme.titleLarge,
                                ),
                                const SizedBox(height: 16),
                                CustomTextField(
                                  controller: _nameController,
                                  label: 'Full Name',
                                  prefixIcon: Icons.person_outline_rounded,
                                  textInputAction: TextInputAction.done,
                                  validator: Validators.validateName,
                                  enabled: !_isSavingName,
                                  onFieldSubmitted: (_) => _saveName(user.uid),
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    Expanded(
                                      child: CustomButton(
                                        label: 'Cancel',
                                        outlined: true,
                                        onPressed: _isSavingName
                                            ? null
                                            : () {
                                                _nameController.text =
                                                    user.name;
                                                setState(
                                                  () => _isEditingName = false,
                                                );
                                              },
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: CustomButton(
                                        label: 'Save',
                                        icon: Icons.check_rounded,
                                        isLoading: _isSavingName,
                                        onPressed: () => _saveName(user.uid),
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
                              subtitle: const Text('Update your display name'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () =>
                                  setState(() => _isEditingName = true),
                            ),
                            const Divider(height: 1),
                            ListTile(
                              leading:
                                  const Icon(Icons.alternate_email_rounded),
                              title: const Text('Change Username'),
                              subtitle: Text(
                                user.formattedUsername.isNotEmpty
                                    ? user.formattedUsername
                                    : 'Set a unique @username',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _showChangeUsernameDialog(user),
                            ),
                            const Divider(height: 1),
                            ListTile(
                              leading: const Icon(Icons.photo_camera_outlined),
                              title: const Text('Change Profile Picture'),
                              subtitle: const Text(
                                'Take photo, choose from gallery, or remove',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => showProfilePhotoOptions(
                                context: context,
                                uid: user.uid,
                                hasExistingPhoto:
                                    user.photoURL.trim().isNotEmpty,
                                firestoreService: _firestoreService,
                              ),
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
    );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: content,
    );
  }
}

class _ChangeUsernameDialog extends StatefulWidget {
  final String uid;
  final String currentUsername;
  final FirestoreService firestoreService;

  const _ChangeUsernameDialog({
    required this.uid,
    required this.currentUsername,
    required this.firestoreService,
  });

  @override
  State<_ChangeUsernameDialog> createState() => _ChangeUsernameDialogState();
}

class _ChangeUsernameDialogState extends State<_ChangeUsernameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  Timer? _debounce;
  bool _isChecking = false;
  bool? _isAvailable;
  String? _statusText;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentUsername);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final cleaned = Validators.normalizeUsername(value);
    if (cleaned.toLowerCase() == widget.currentUsername.toLowerCase()) {
      setState(() {
        _isChecking = false;
        _isAvailable = null;
        _statusText = 'Current username';
      });
      return;
    }

    if (Validators.validateUsername(cleaned) != null) {
      setState(() {
        _isChecking = false;
        _isAvailable = null;
        _statusText = null;
      });
      return;
    }

    setState(() {
      _isChecking = true;
      _isAvailable = null;
      _statusText = 'Checking @$cleaned...';
    });

    _debounce = Timer(const Duration(milliseconds: 400), () async {
      try {
        final available =
            await widget.firestoreService.isUsernameAvailable(cleaned);
        if (!mounted) return;
        setState(() {
          _isChecking = false;
          _isAvailable = available;
          _statusText = available
              ? '@$cleaned is available'
              : '@$cleaned is already taken';
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isChecking = false;
          _isAvailable = null;
          _statusText = null;
        });
      }
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);

    try {
      await widget.firestoreService.claimOrChangeUsername(
        uid: widget.uid,
        newUsername: _controller.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Username updated successfully.'),
            backgroundColor: AppColors.successGreen,
          ),
        );
    } on UsernameException catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _isAvailable = false;
          _statusText = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _statusText = 'Failed to update username: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Change Username'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _controller,
              enabled: !_isSaving,
              onChanged: _onChanged,
              validator: Validators.validateUsername,
              decoration: InputDecoration(
                labelText: 'New Username',
                prefixText: '@',
                prefixIcon: const Icon(Icons.alternate_email_rounded),
                suffixIcon: _isChecking
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _isAvailable == true
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.successGreen,
                          )
                        : _isAvailable == false
                            ? const Icon(
                                Icons.cancel_rounded,
                                color: AppColors.errorRed,
                              )
                            : null,
              ),
            ),
            if (_statusText != null) ...[
              const SizedBox(height: 8),
              Text(
                _statusText!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _isAvailable == true
                      ? AppColors.successGreen
                      : _isAvailable == false
                          ? AppColors.errorRed
                          : theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
