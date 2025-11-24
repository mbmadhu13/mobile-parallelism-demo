import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/status_item.dart';

/// Service responsible for:
/// - Scanning WhatsApp / WhatsApp Business status folders
/// - Scanning saved statuses in the app's own folder
/// - Copying (saving) and deleting status files
/// - Auto-downloading newly viewed statuses when enabled
///
/// If WhatsApp changes its folder structure in the future, update the
/// [_candidateStatusDirectories] method below.
///
/// On most modern Android devices, WhatsApp status folders will be one of:
/// - /storage/emulated/0/WhatsApp/Media/.Statuses
/// - /storage/emulated/0/WhatsApp Business/Media/.Statuses
/// - /storage/emulated/0/Android/media/com.whatsapp/WhatsApp/Media/.Statuses
/// - /storage/emulated/0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses
class StatusService {
  StatusService();

  static const String _savedMapPrefsKey = 'saved_statuses_map';

  // If WhatsApp changes status paths, update these base paths.
  static const String _externalRoot = '/storage/emulated/0';

  List<Directory> _candidateStatusDirectories() {
    return [
      // Legacy WhatsApp paths
      Directory('$_externalRoot/WhatsApp/Media/.Statuses'),
      Directory('$_externalRoot/WhatsApp Business/Media/.Statuses'),

      // Scoped storage style paths (Android 11+)
      Directory(
          '$_externalRoot/Android/media/com.whatsapp/WhatsApp/Media/.Statuses'),
      Directory(
          '$_externalRoot/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses'),
    ];
  }

  bool _isImageFile(String path) {
    final ext = p.extension(path).toLowerCase();
    return ['.jpg', '.jpeg', '.png', '.webp', '.heic'].contains(ext);
  }

  bool _isVideoFile(String path) {
    final ext = p.extension(path).toLowerCase();
    return ['.mp4', '.3gp', '.avi', '.mov', '.mkv', '.webm'].contains(ext);
  }

  StatusType? _inferType(String path) {
    if (_isImageFile(path)) return StatusType.image;
    if (_isVideoFile(path)) return StatusType.video;
    return null;
  }

  Future<Map<String, String>> _loadSavedMap() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_savedMapPrefsKey);
    if (jsonStr == null || jsonStr.isEmpty) {
      return <String, String>{};
    }

    try {
      final decoded = json.decode(jsonStr) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key, value as String),
      );
    } catch (_) {
      return <String, String>{};
    }
  }

  Future<void> _persistSavedMap(Map<String, String> map) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = json.encode(map);
    await prefs.setString(_savedMapPrefsKey, jsonStr);
  }

  Future<Directory> _getAppBaseDirectory() async {
    // We use the app-specific external directory. This works well with
    // scoped storage and does not require MANAGE_EXTERNAL_STORAGE.
    final base = await getExternalStorageDirectory();
    if (base == null) {
      throw Exception('Unable to resolve external storage directory');
    }

    final root = Directory(p.join(base.path, 'StatusSaver'));
    if (!root.existsSync()) {
      root.createSync(recursive: true);
    }
    return root;
  }

  Future<Directory> _getAppSubDirectory(StatusType type) async {
    final root = await _getAppBaseDirectory();
    final subFolder = type == StatusType.image ? 'Images' : 'Videos';
    final dir = Directory(p.join(root.path, subFolder));
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  /// Scans WhatsApp / WhatsApp Business status folders and returns
  /// the current list of statuses.
  ///
  /// Each [StatusItem] knows if it has already been saved based on
  /// the saved map persisted in SharedPreferences.
  Future<List<StatusItem>> loadCurrentStatuses() async {
    final savedMap = await _loadSavedMap();
    final seen = <String>{};
    final items = <StatusItem>[];

    for (final dir in _candidateStatusDirectories()) {
      if (!dir.existsSync()) continue;

      for (final entity in dir.listSync()) {
        if (entity is! File) continue;
        final path = entity.path;
        if (seen.contains(path)) continue;

        final type = _inferType(path);
        if (type == null) continue;

        seen.add(path);

        final modified = entity.lastModifiedSync();
        final savedPath = savedMap[path];
        final isSaved =
            savedPath != null && File(savedPath).existsSync();

        final item = StatusItem(
          id: path,
          originalPath: path,
          savedPath: savedPath,
          type: type,
          isFavorite: false,
          isSaved: isSaved,
          modifiedAt: modified,
          fromBusiness: path.contains('WhatsApp Business') ||
              path.contains('com.whatsapp.w4b'),
        );

        items.add(item);
      }
    }

    items.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return items;
  }

  /// Returns all statuses that have been saved into the app's own folder.
  ///
  /// This uses the saved map and cleans up any entries whose files
  /// no longer exist.
  Future<List<StatusItem>> loadSavedStatuses() async {
    final savedMap = await _loadSavedMap();
    final items = <StatusItem>[];
    final toRemove = <String>[];

    savedMap.forEach((original, savedPath) {
      final file = File(savedPath);
      if (!file.existsSync()) {
        toRemove.add(original);
        return;
      }

      final type = _inferType(savedPath);
      if (type == null) {
        toRemove.add(original);
        return;
      }

      final modified = file.lastModifiedSync();

      items.add(
        StatusItem(
          id: savedPath,
          originalPath: original,
          savedPath: savedPath,
          type: type,
          isFavorite: false,
          isSaved: true,
          modifiedAt: modified,
          fromBusiness: original.contains('WhatsApp Business') ||
              original.contains('com.whatsapp.w4b'),
        ),
      );
    });

    if (toRemove.isNotEmpty) {
      for (final key in toRemove) {
        savedMap.remove(key);
      }
      await _persistSavedMap(savedMap);
    }

    items.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return items;
  }

  /// Copies the given status file to the app's StatusSaver folder.
  ///
  /// The destination is:
  ///   <external_app_dir>/StatusSaver/Images   (for images)
  ///   <external_app_dir>/StatusSaver/Videos   (for videos)
  ///
  /// Returns the saved path, or null if the save failed.
  Future<String?> saveStatus(StatusItem item) async {
    final originalFile = File(item.originalPath);
    if (!originalFile.existsSync()) {
      return null;
    }

    final savedMap = await _loadSavedMap();
    final existing = savedMap[item.originalPath];
    if (existing != null && File(existing).existsSync()) {
      // Already saved.
      return existing;
    }

    final targetDir = await _getAppSubDirectory(item.type);
    final basename = p.basename(item.originalPath);
    var destPath = p.join(targetDir.path, basename);

    // Avoid overwriting existing files with same name.
    if (File(destPath).existsSync()) {
      final nameWithoutExt = p.basenameWithoutExtension(basename);
      final ext = p.extension(basename);
      var counter = 1;
      while (File(destPath).existsSync()) {
        destPath = p.join(
          targetDir.path,
          '$nameWithoutExt_$counter$ext',
        );
        counter++;
      }
    }

    final copied = await originalFile.copy(destPath);
    savedMap[item.originalPath] = copied.path;
    await _persistSavedMap(savedMap);
    return copied.path;
  }

  /// Deletes a single saved status.
  Future<void> deleteSaved(StatusItem item) async {
    final savedMap = await _loadSavedMap();

    // Try deleting by originalPath first.
    final savedPathFromOriginal = savedMap[item.originalPath];
    if (savedPathFromOriginal != null) {
      final file = File(savedPathFromOriginal);
      if (file.existsSync()) {
        await file.delete();
      }
      savedMap.remove(item.originalPath);
      await _persistSavedMap(savedMap);
      return;
    }

    // Fallback: find by savedPath.
    if (item.savedPath != null) {
      String? toRemoveKey;
      savedMap.forEach((key, value) {
        if (value == item.savedPath) {
          toRemoveKey = key;
        }
      });

      if (toRemoveKey != null) {
        final file = File(item.savedPath!);
        if (file.existsSync()) {
          await file.delete();
        }
        savedMap.remove(toRemoveKey);
        await _persistSavedMap(savedMap);
      }
    }
  }

  /// Deletes multiple saved statuses in one go.
  Future<void> deleteSavedBulk(List<StatusItem> items) async {
    for (final item in items) {
      await deleteSaved(item);
    }
  }

  /// Automatically saves any new statuses that are not yet saved.
  ///
  /// This is invoked when the "Auto save viewed statuses" toggle is enabled.
  /// It runs in-app (not as a background service), so it is typically called
  /// when the statuses screen is opened or refreshed.
  Future<void> autoSaveNewStatuses() async {
    final current = await loadCurrentStatuses();
    for (final item in current) {
      if (!item.isSaved) {
        await saveStatus(item);
      }
    }
  }
}