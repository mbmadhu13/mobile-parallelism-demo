import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

/// Handles all storage / media permission logic.
///
/// On Android 13+ this will use the media-specific permissions when available.
/// On older Android versions it falls back to READ/WRITE_EXTERNAL_STORAGE.
///
/// NOTE:
/// - The corresponding permission entries must exist in AndroidManifest.xml.
/// - If you publish to Play Store, review Google's latest policy around
///   storage/media permissions and adjust accordingly.
class PermissionService {
  Future<bool> ensureStoragePermission() async {
    if (!Platform.isAndroid) {
      return true;
    }

    // If already granted, short-circuit.
    if (await _hasStoragePermission()) {
      return true;
    }

    // Request a combination of relevant permissions. The plugin will ignore
    // any that are not applicable to the current Android version.
    final requested = await [
      Permission.storage,
      Permission.photos,
      Permission.videos,
    ].request();

    final granted = requested.values.any((status) => status.isGranted);
    return granted || await _hasStoragePermission();
  }

  Future<bool> _hasStoragePermission() async {
    final storageGranted = await Permission.storage.isGranted;
    final photosGranted = await Permission.photos.isGranted;
    final videosGranted = await Permission.videos.isGranted;

    return storageGranted || photosGranted || videosGranted;
  }

  Future<bool> isPermanentlyDenied() async {
    final storageDenied = await Permission.storage.isPermanentlyDenied;
    final photosDenied = await Permission.photos.isPermanentlyDenied;
    final videosDenied = await Permission.videos.isPermanentlyDenied;

    return storageDenied || photosDenied || videosDenied;
  }

  Future<void> openAppSettingsIfNeeded() async {
    if (await isPermanentlyDenied()) {
      await openAppSettings();
    }
  }
}