import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/validators.dart';
import '../widgets/custom_button.dart';
import '../widgets/wechat_logo.dart';

/// Prompts existing users without a username to claim a unique `@username`.
class UsernameSetupScreen extends StatefulWidget {
  static const String routeName = '/username-setup';

  const UsernameSetupScreen({super.key});

  @override
  State<UsernameSetupScreen> createState() => _UsernameSetupScreenState();
}

class _UsernameSetupScreenState extends State<UsernameSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _firestoreService = FirestoreService();

  Timer? _debounce;
  bool _isChecking = false;
  bool? _isAvailable;
  String? _availabilityMessage;
  bool _isSaving = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _usernameController.dispose();
    super.dispose();
  }

  void _onUsernameChanged(String value) {
    _debounce?.cancel();
    final cleaned = Validators.normalizeUsername(value);
    final validationError = Validators.validateUsername(cleaned);
    if (validationError != null) {
      setState(() {
        _isChecking = false;
        _isAvailable = null;
        _availabilityMessage = null;
      });
      return;
    }

    setState(() {
      _isChecking = true;
      _isAvailable = null;
      _availabilityMessage = 'Checking @$cleaned...';
    });

    _debounce = Timer(const Duration(milliseconds: 450), () async {
      try {
        final available =
            await _firestoreService.isUsernameAvailable(cleaned);
        if (!mounted) return;
        setState(() {
          _isChecking = false;
          _isAvailable = available;
          _availabilityMessage = available
              ? '@$cleaned is available'
              : '@$cleaned is already taken';
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isChecking = false;
          _isAvailable = null;
          _availabilityMessage = null;
        });
      }
    });
  }

  Future<void> _saveUsername() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _isSaving = true);
    try {
      await _firestoreService.claimOrChangeUsername(
        uid: uid,
        newUsername: _usernameController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Username claimed successfully!'),
            backgroundColor: AppColors.successGreen,
          ),
        );
    } on UsernameException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(e.message),
              backgroundColor: AppColors.errorRed,
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Could not save username: $e'),
              backgroundColor: AppColors.errorRed,
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(
                          child: WechatLogo(size: 56, showTitle: false),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Choose your @username',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Pick a unique username so friends can find and message you on WECHAT.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _usernameController,
                          enabled: !_isSaving,
                          onChanged: _onUsernameChanged,
                          validator: Validators.validateUsername,
                          decoration: InputDecoration(
                            labelText: 'Username',
                            hintText: 'adi_123',
                            prefixText: '@',
                            prefixIcon: const Icon(Icons.alternate_email_rounded),
                            suffixIcon: _isChecking
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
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
                        if (_availabilityMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _availabilityMessage!,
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
                        const SizedBox(height: 20),
                        CustomButton(
                          label: 'Continue to WECHAT',
                          icon: Icons.check_rounded,
                          isLoading: _isSaving,
                          onPressed: _saveUsername,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
