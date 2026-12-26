import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:image_picker/image_picker.dart';

import '../l10n/tr_text.dart';
import '../api/upload_file.dart';
import '../config/app_config.dart';
import '../widgets/dialogs/dialogs.dart';

enum _Source { camera, gallery, file }

bool get _isPhone =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Lets the user choose a photo or document and enforces the size limit.
Future<UploadFile?> pickUpload(BuildContext context,
    {bool imageOnly = false}) async {
  var source = _Source.file;
  if (_isPhone) {
    final chosen = await showModalBottomSheet<_Source>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(sheet, _Source.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Photo gallery'),
              onTap: () => Navigator.pop(sheet, _Source.gallery),
            ),
            if (!imageOnly)
              ListTile(
                leading: const Icon(Icons.attach_file),
                title: const Text('Choose a file'),
                onTap: () => Navigator.pop(sheet, _Source.file),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return null;
    source = chosen;
  }

  try {
    XFile? picked;
    if (source == _Source.file) {
      picked = imageOnly
          ? await openFile(acceptedTypeGroups: const <XTypeGroup>[
              XTypeGroup(
                label: 'Images',
                extensions: <String>['jpg', 'jpeg', 'png', 'webp'],
                mimeTypes: <String>['image/jpeg', 'image/png', 'image/webp'],
                uniformTypeIdentifiers: <String>['public.image'],
              ),
            ])
          : await openFile(acceptedTypeGroups: const <XTypeGroup>[
              XTypeGroup(
                label: 'Documents & Images',
                extensions: <String>['pdf', 'jpg', 'jpeg', 'png', 'webp'],
                mimeTypes: <String>[
                  'application/pdf',
                  'image/jpeg',
                  'image/png',
                  'image/webp'
                ],
              ),
            ]);
    } else {
      final image = await ImagePicker().pickImage(
        source: source == _Source.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      picked = image;
    }
    if (picked == null) return null;

    final ext = picked.name.split('.').last.toLowerCase();
    final allowedImage = const {'jpg', 'jpeg', 'png', 'webp'};
    final allowedDoc = const {'pdf', 'jpg', 'jpeg', 'png', 'webp'};

    if (imageOnly && !allowedImage.contains(ext)) {
      if (context.mounted) {
        showMessage(context, 'Only JPG, PNG and WEBP images are allowed.',
            error: true);
      }
      return null;
    }
    if (!imageOnly && !allowedDoc.contains(ext)) {
      if (context.mounted) {
        showMessage(context, 'Only PDF, JPG, PNG and WEBP files are allowed.',
            error: true);
      }
      return null;
    }

    final bytes = await picked.readAsBytes();
    if (bytes.length > AppConfig.maxUploadBytes) {
      if (context.mounted) {
        showMessage(context, 'The file must be smaller than 10 MB.',
            error: true);
      }
      return null;
    }
    return UploadFile(name: picked.name, bytes: bytes);
  } catch (_) {
    if (context.mounted) {
      showMessage(context, 'Could not open the file.', error: true);
    }
    return null;
  }
}
