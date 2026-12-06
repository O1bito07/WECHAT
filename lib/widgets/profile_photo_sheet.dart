import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../utils/app_colors.dart';

/// Displays a bottom sheet for capturing, picking, or removing a profile photo.
Future<void> showProfilePhotoOptions({
  required BuildContext context,
  required String uid,
  required bool hasExistingPhoto,
  FirestoreService? firestoreService,
  StorageService? storageService,
}) async {
  final picker = ImagePicker();
  final fs = firestoreService ?? FirestoreService();
  final storage = storageService ?? StorageService();

  final action = await showModalBottomSheet<_PhotoAction>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Theme.of(sheetContext).colorScheme.outline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Take Photo'),
            onTap: () => Navigator.of(sheetContext).pop(_PhotoAction.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from Gallery'),
            onTap: () => Navigator.of(sheetContext).pop(_PhotoAction.gallery),
          ),
          if (hasExistingPhoto)
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.errorRed,
              ),
              title: const Text(
                'Remove Photo',
                style: TextStyle(color: AppColors.errorRed),
              ),
              onTap: () => Navigator.of(sheetContext).pop(_PhotoAction.remove),
            ),
          ListTile(
            leading: const Icon(Icons.close_rounded),
            title: const Text('Cancel'),
            onTap: () => Navigator.of(sheetContext).pop(_PhotoAction.cancel),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  if (action == null || action == _PhotoAction.cancel || !context.mounted) {
    return;
  }

  if (action == _PhotoAction.remove) {
    try {
      await fs.updatePhotoUrl(uid: uid, photoURL: '');
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Profile photo removed.'),
              backgroundColor: AppColors.successGreen,
            ),
          );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Could not remove photo: $e'),
              backgroundColor: AppColors.errorRed,
            ),
          );
      }
    }
    return;
  }

  XFile? picked;
  try {
    picked = await picker.pickImage(
      source: action == _PhotoAction.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
  } on PlatformException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              e.message ?? 'Camera or gallery permission was denied.',
            ),
            backgroundColor: AppColors.errorRed,
          ),
        );
    }
    return;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Unable to access image picker: $e'),
            backgroundColor: AppColors.errorRed,
          ),
        );
    }
    return;
  }

  if (picked == null || !context.mounted) return;

  final bytes = await picked.readAsBytes();
  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => _PhotoPreviewDialog(
      bytes: bytes,
      file: picked!,
      uid: uid,
      firestoreService: fs,
      storageService: storage,
    ),
  );
}

enum _PhotoAction { camera, gallery, remove, cancel }

class _PhotoPreviewDialog extends StatefulWidget {
  final Uint8List bytes;
  final XFile file;
  final String uid;
  final FirestoreService firestoreService;
  final StorageService storageService;

  const _PhotoPreviewDialog({
    required this.bytes,
    required this.file,
    required this.uid,
    required this.firestoreService,
    required this.storageService,
  });

  @override
  State<_PhotoPreviewDialog> createState() => _PhotoPreviewDialogState();
}

class _PhotoPreviewDialogState extends State<_PhotoPreviewDialog> {
  bool _isUploading = false;
  double _progress = 0;
  String? _error;

  Future<void> _upload() async {
    setState(() {
      _isUploading = true;
      _progress = 0;
      _error = null;
    });

    try {
      final url = await widget.storageService.uploadProfilePhoto(
        uid: widget.uid,
        file: widget.file,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      await widget.firestoreService.updatePhotoUrl(
        uid: widget.uid,
        photoURL: url,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Profile picture updated!'),
            backgroundColor: AppColors.successGreen,
          ),
        );
    } on StorageFailure catch (e) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _error = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _error = 'Upload failed: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Preview Profile Photo'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipOval(
            child: Image.memory(
              widget.bytes,
              width: 140,
              height: 140,
              fit: BoxFit.cover,
            ),
          ),
          if (_isUploading) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
            const SizedBox(height: 6),
            Text(
              'Uploading ${(_progress * 100).round()}%...',
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.errorRed,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isUploading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isUploading ? null : _upload,
          child: const Text('Upload'),
        ),
      ],
    );
  }
}
