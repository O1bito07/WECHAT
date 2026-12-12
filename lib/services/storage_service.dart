import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../firebase_options.dart';

/// User-facing exception thrown by [StorageService].
class StorageFailure implements Exception {
  final String message;

  const StorageFailure(this.message);

  @override
  String toString() => message;
}

/// Handles profile photo validation, upload to Firebase Storage, and verification.
class StorageService {
  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const Set<String> _allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  final FirebaseStorage _storage;

  StorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  /// Validates, uploads [file] to `profile_pictures/{uid}/profile_{timestamp}.{ext}`,
  /// verifies the uploaded object exists, and returns its download URL.
  Future<String> uploadProfilePhoto({
    required String uid,
    required XFile file,
    void Function(double progress)? onProgress,
  }) async {
    final bucket = DefaultFirebaseOptions.currentPlatform.storageBucket;
    if (bucket == null || bucket.trim().isEmpty) {
      throw const StorageFailure(
        'Firebase Storage bucket is not configured. Enable Storage in Firebase Console (Blaze plan) and re-run flutterfire configure.',
      );
    }

    final ext = _extractExtension(file);
    if (!_allowedExtensions.contains(ext)) {
      throw const StorageFailure(
        'Unsupported image format. Please choose a JPG, PNG, or WebP image.',
      );
    }

    final Uint8List bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const StorageFailure('Selected image file is empty.');
    }
    if (bytes.lengthInBytes > maxFileSizeBytes) {
      throw const StorageFailure(
        'Image is too large. Please select an image smaller than 5 MB.',
      );
    }

    final contentType = ext == 'png'
        ? 'image/png'
        : ext == 'webp'
            ? 'image/webp'
            : 'image/jpeg';

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final ref =
        _storage.ref().child('profile_pictures/$uid/profile_$timestamp.$ext');

    try {
      final uploadTask = ref.putData(
        bytes,
        SettableMetadata(contentType: contentType),
      );

      if (onProgress != null) {
        uploadTask.snapshotEvents.listen((snapshot) {
          if (snapshot.totalBytes > 0) {
            onProgress(snapshot.bytesTransferred / snapshot.totalBytes);
          }
        });
      }

      final snapshot = await uploadTask;
      if (snapshot.state != TaskState.success) {
        throw const StorageFailure('Upload did not complete. Please try again.');
      }

      // Verify the object exists at the exact reference before requesting URL.
      await ref.getMetadata();
      return await ref.getDownloadURL();
    } on FirebaseException catch (e) {
      if (e.code == 'unauthorized' || e.code == 'permission-denied') {
        throw const StorageFailure(
          'Permission denied. Make sure you are signed in and Storage rules are deployed.',
        );
      }
      if (e.code == 'object-not-found' ||
          e.code == 'bucket-not-found' ||
          e.code == 'project-not-found' ||
          e.code == 'unknown') {
        throw const StorageFailure(
          'Firebase Storage bucket is not provisioned on this project yet. Enable Storage in Firebase Console (Blaze plan required on new projects).',
        );
      }
      throw StorageFailure(
        e.message ?? 'Failed to upload profile photo (${e.code}).',
      );
    }
  }

  String _extractExtension(XFile file) {
    final name = file.name.toLowerCase();
    final dotIndex = name.lastIndexOf('.');
    if (dotIndex != -1 && dotIndex + 1 < name.length) {
      return name.substring(dotIndex + 1);
    }
    final mime = (file.mimeType ?? '').toLowerCase();
    if (mime.contains('png')) return 'png';
    if (mime.contains('webp')) return 'webp';
    return 'jpg';
  }
}
