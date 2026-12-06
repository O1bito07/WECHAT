import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

/// Manages user profile documents in the `users` Firestore collection.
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

  Future<void> createUserProfile(UserModel user) async {
    await _usersCollection.doc(user.uid).set({
      'uid': user.uid,
      'name': user.name.trim(),
      'email': user.email.trim(),
      'photoURL': user.photoURL.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Ensures a Firestore user document exists for [firebaseUser] without
  /// overwriting an existing profile.
  Future<void> ensureUserProfile(User firebaseUser) async {
    final docRef = _usersCollection.doc(firebaseUser.uid);
    final snapshot = await docRef.get();
    if (snapshot.exists) return;

    final fallbackName = (firebaseUser.displayName ?? '').trim().isNotEmpty
        ? firebaseUser.displayName!.trim()
        : (firebaseUser.email ?? 'WeChat User').split('@').first;

    await docRef.set({
      'uid': firebaseUser.uid,
      'name': fallbackName,
      'email': firebaseUser.email ?? '',
      'photoURL': firebaseUser.photoURL ?? '',
      'createdAt': FieldValue.serverTimestamp(),
    });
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

  Future<void> updateUserProfile({
    required String uid,
    required String name,
    String? photoURL,
  }) async {
    final trimmedName = name.trim();
    final trimmedPhoto = (photoURL ?? '').trim();

    await _usersCollection.doc(uid).update({
      'name': trimmedName,
      'photoURL': trimmedPhoto,
    });

    final current = _auth.currentUser;
    if (current != null && current.uid == uid) {
      await current.updateDisplayName(trimmedName);
      await current.updatePhotoURL(trimmedPhoto.isEmpty ? null : trimmedPhoto);
    }
  }
}
