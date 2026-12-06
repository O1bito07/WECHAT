import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../utils/validators.dart';

/// Thrown when a username reservation or update fails due to conflict or validation.
class UsernameException implements Exception {
  final String message;

  const UsernameException(this.message);

  @override
  String toString() => message;
}

/// Manages user profile documents (`users`) and unique username reservations (`usernames`).
class FirestoreService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _usernamesCollection =>
      _firestore.collection('usernames');

  /// Checks whether [rawUsername] (with or without `@`) is available.
  Future<bool> isUsernameAvailable(String rawUsername) async {
    final cleaned = Validators.normalizeUsername(rawUsername);
    if (Validators.validateUsername(cleaned) != null) return false;
    final lower = cleaned.toLowerCase();
    final doc = await _usernamesCollection.doc(lower).get();
    return !doc.exists;
  }

  /// Atomically reserves [username] and creates the `users/{uid}` profile.
  Future<void> createUserWithUniqueUsername({
    required UserModel user,
    required String username,
  }) async {
    final cleaned = Validators.normalizeUsername(username);
    final validationError = Validators.validateUsername(cleaned);
    if (validationError != null) {
      throw UsernameException(validationError);
    }

    final lower = cleaned.toLowerCase();
    final userRef = _usersCollection.doc(user.uid);
    final usernameRef = _usernamesCollection.doc(lower);

    await _firestore.runTransaction((transaction) async {
      final usernameSnap = await transaction.get(usernameRef);
      if (usernameSnap.exists) {
        final existingUid = usernameSnap.data()?['uid'] as String?;
        if (existingUid != user.uid) {
          throw UsernameException('Username @$cleaned is already taken.');
        }
      }

      transaction.set(usernameRef, {
        'uid': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.set(userRef, {
        'uid': user.uid,
        'name': user.name.trim(),
        'username': cleaned,
        'usernameLowercase': lower,
        'email': user.email.trim(),
        'photoURL': user.photoURL.trim(),
        'isOnline': true,
        'lastSeen': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Atomically claims or changes a user's unique username, releasing the old one.
  Future<void> claimOrChangeUsername({
    required String uid,
    required String newUsername,
  }) async {
    final cleaned = Validators.normalizeUsername(newUsername);
    final validationError = Validators.validateUsername(cleaned);
    if (validationError != null) {
      throw UsernameException(validationError);
    }

    final newLower = cleaned.toLowerCase();
    final userRef = _usersCollection.doc(uid);
    final newUsernameRef = _usernamesCollection.doc(newLower);

    await _firestore.runTransaction((transaction) async {
      final userSnap = await transaction.get(userRef);
      if (!userSnap.exists) {
        throw const UsernameException('User profile not found.');
      }

      final oldLower =
          (userSnap.data()?['usernameLowercase'] as String?) ?? '';

      if (oldLower == newLower) {
        transaction.update(userRef, {
          'username': cleaned,
          'usernameLowercase': newLower,
        });
        return;
      }

      final newUsernameSnap = await transaction.get(newUsernameRef);
      if (newUsernameSnap.exists) {
        final ownerUid = newUsernameSnap.data()?['uid'] as String?;
        if (ownerUid != uid) {
          throw UsernameException('Username @$cleaned is already taken.');
        }
      }

      if (oldLower.isNotEmpty) {
        transaction.delete(_usernamesCollection.doc(oldLower));
      }

      transaction.set(newUsernameRef, {
        'uid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(userRef, {
        'username': cleaned,
        'usernameLowercase': newLower,
      });
    });
  }

  /// Ensures a Firestore user document exists for [firebaseUser] without
  /// overwriting an existing profile.
  Future<void> ensureUserProfile(User firebaseUser) async {
    final docRef = _usersCollection.doc(firebaseUser.uid);
    final snapshot = await docRef.get();
    if (snapshot.exists) {
      await setUserPresence(firebaseUser.uid, isOnline: true);
      return;
    }

    final fallbackName = (firebaseUser.displayName ?? '').trim().isNotEmpty
        ? firebaseUser.displayName!.trim()
        : (firebaseUser.email ?? 'WeChat User').split('@').first;

    await docRef.set({
      'uid': firebaseUser.uid,
      'name': fallbackName,
      'username': '',
      'usernameLowercase': '',
      'email': firebaseUser.email ?? '',
      'photoURL': firebaseUser.photoURL ?? '',
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setUserPresence(String uid, {required bool isOnline}) async {
    if (uid.isEmpty) return;
    try {
      await _usersCollection.doc(uid).update({
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Presence updates are best-effort.
    }
  }

  Future<UserModel?> getUserProfile(String uid) async {
    if (uid.isEmpty) return null;
    final doc = await _usersCollection.doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromDocument(doc);
  }

  Stream<UserModel?> streamUserProfile(String uid) {
    if (uid.isEmpty) return Stream<UserModel?>.value(null);
    return _usersCollection.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromDocument(doc);
    });
  }

  /// Streams all registered users except [currentUid], sorted by name.
  Stream<List<UserModel>> streamAllOtherUsers(String currentUid) {
    return _usersCollection.snapshots().map((snapshot) {
      final users = snapshot.docs
          .map(UserModel.fromDocument)
          .where((user) => user.uid.isNotEmpty && user.uid != currentUid)
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return users;
    });
  }

  /// Searches users by unique username prefix (case-insensitive, with or without `@`),
  /// excluding [currentUid].
  Future<List<UserModel>> searchUsersByUsername(
    String rawQuery, {
    required String currentUid,
  }) async {
    final cleaned = Validators.normalizeUsername(rawQuery).toLowerCase();
    if (cleaned.isEmpty) return const [];

    final snapshot = await _usersCollection
        .where('usernameLowercase', isGreaterThanOrEqualTo: cleaned)
        .where('usernameLowercase', isLessThan: '$cleaned\uf8ff')
        .limit(25)
        .get();

    return snapshot.docs
        .map(UserModel.fromDocument)
        .where((user) => user.uid.isNotEmpty && user.uid != currentUid)
        .toList();
  }

  Future<void> updateUserProfile({
    required String uid,
    required String name,
    String? photoURL,
  }) async {
    final trimmedName = name.trim();
    final updates = <String, dynamic>{
      'name': trimmedName,
    };
    if (photoURL != null) {
      updates['photoURL'] = photoURL.trim();
    }

    await _usersCollection.doc(uid).update(updates);

    final current = _auth.currentUser;
    if (current != null && current.uid == uid) {
      await current.updateDisplayName(trimmedName);
      if (photoURL != null) {
        final trimmedPhoto = photoURL.trim();
        await current.updatePhotoURL(trimmedPhoto.isEmpty ? null : trimmedPhoto);
      }
    }
  }

  Future<void> updatePhotoUrl({
    required String uid,
    required String photoURL,
  }) async {
    final trimmedPhoto = photoURL.trim();
    await _usersCollection.doc(uid).update({'photoURL': trimmedPhoto});

    final current = _auth.currentUser;
    if (current != null && current.uid == uid) {
      await current.updatePhotoURL(trimmedPhoto.isEmpty ? null : trimmedPhoto);
    }
  }
}
