import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../utils/validators.dart';
import 'firestore_service.dart';
import 'notification_service.dart';

/// User-facing exception thrown by [AuthService].
class AuthFailure implements Exception {
  final String message;

  const AuthFailure(this.message);

  @override
  String toString() => message;
}

/// Handles Firebase Authentication and synchronizes user profiles with Firestore.
class AuthService {
  final FirebaseAuth _auth;
  final FirestoreService _firestoreService;

  AuthService({
    FirebaseAuth? auth,
    FirestoreService? firestoreService,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestoreService = firestoreService ?? FirestoreService();

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserModel> registerWithEmail({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    final cleanedUsername = Validators.normalizeUsername(username);

    final usernameError = Validators.validateUsername(cleanedUsername);
    if (usernameError != null) {
      throw AuthFailure(usernameError);
    }

    try {
      final available =
          await _firestoreService.isUsernameAvailable(cleanedUsername);
      if (!available) {
        throw AuthFailure('Username @$cleanedUsername is already taken.');
      }

      final credential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Registration failed. Please try again.');
      }

      await user.updateDisplayName(trimmedName);

      final userModel = UserModel(
        uid: user.uid,
        name: trimmedName,
        username: cleanedUsername,
        usernameLowercase: cleanedUsername.toLowerCase(),
        email: user.email ?? trimmedEmail,
        photoURL: user.photoURL ?? '',
        isOnline: true,
      );

      await _firestoreService.createUserWithUniqueUsername(
        user: userModel,
        username: cleanedUsername,
      );
      return userModel;
    } on UsernameException catch (e) {
      throw AuthFailure(e.message);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapAuthError(e));
    } on FirebaseException catch (e) {
      throw AuthFailure(
        e.message ?? 'Could not save user profile. Please try again.',
      );
    }
  }

  Future<User> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Sign in failed. Please try again.');
      }

      await _firestoreService.ensureUserProfile(user);
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapAuthError(e));
    } on FirebaseException catch (e) {
      throw AuthFailure(
        e.message ?? 'Database error while signing in. Please try again.',
      );
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final trimmedEmail = email.trim();
    try {
      await _auth.sendPasswordResetEmail(email: trimmedEmail);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapAuthError(e));
    }
  }

  Future<void> signOut() async {
    await NotificationService.instance.removeCurrentToken();
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      await _firestoreService.setUserPresence(uid, isOnline: false);
    }
    await _auth.signOut();
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account already exists for this email address.';
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in Firebase Authentication.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. Please check your credentials.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
    }
  }
}
