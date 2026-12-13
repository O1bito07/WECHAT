import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

/// User-facing exception thrown by [StorageService].
class StorageFailure implements Exception {
  final String message;

  const StorageFailure(this.message);

  @override
  String toString() => message;
}

/// Handles profile photo validation and upload to Cloudinary's free plan
/// without exposing API secrets in frontend code.
class StorageService {
  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const Set<String> _allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  static const String _cloudName = String.fromEnvironment('CLOUDINARY_CLOUD_NAME');
  static const String _uploadPreset =
      String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET');
  static const String _signatureEndpoint =
      String.fromEnvironment('CLOUDINARY_SIGNATURE_ENDPOINT');

  /// Validates and uploads [file] to Cloudinary, returning the `secure_url`.
  Future<String> uploadProfilePhoto({
    required String uid,
    required XFile file,
    void Function(double progress)? onProgress,
  }) async {
    if (_cloudName.isEmpty ||
        (_uploadPreset.isEmpty && _signatureEndpoint.isEmpty)) {
      throw const StorageFailure(
        'Cloudinary is not configured yet. Provide CLOUDINARY_CLOUD_NAME and CLOUDINARY_UPLOAD_PRESET (or CLOUDINARY_SIGNATURE_ENDPOINT) via --dart-define.',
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

    onProgress?.call(0.2);

    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
      );
      final request = http.MultipartRequest('POST', uri)
        ..fields['folder'] = 'convo/profile_pictures/$uid';

      if (_signatureEndpoint.isNotEmpty) {
        final sigRes = await http.post(
          Uri.parse(_signatureEndpoint),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'uid': uid, 'folder': 'convo/profile_pictures/$uid'}),
        );
        if (sigRes.statusCode != 200) {
          throw const StorageFailure(
            'Could not obtain upload signature from backend.',
          );
        }
        final sigData = jsonDecode(sigRes.body) as Map<String, dynamic>;
        request.fields['signature'] = sigData['signature'].toString();
        request.fields['timestamp'] = sigData['timestamp'].toString();
        request.fields['api_key'] = sigData['apiKey'].toString();
      } else {
        request.fields['upload_preset'] = _uploadPreset;
      }

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: 'profile_${DateTime.now().millisecondsSinceEpoch}.$ext',
        ),
      );

      onProgress?.call(0.6);
      final streamed = await request.send();
      final body = await streamed.stream.bytesToString();
      onProgress?.call(1.0);

      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        throw StorageFailure(
          'Cloudinary upload failed (${streamed.statusCode}): $body',
        );
      }

      final jsonMap = jsonDecode(body) as Map<String, dynamic>;
      final secureUrl = jsonMap['secure_url'] as String?;
      if (secureUrl == null || secureUrl.isEmpty) {
        throw const StorageFailure('Cloudinary did not return an image URL.');
      }
      return secureUrl;
    } on StorageFailure {
      rethrow;
    } catch (e) {
      throw StorageFailure('Failed to upload profile photo: $e');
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
