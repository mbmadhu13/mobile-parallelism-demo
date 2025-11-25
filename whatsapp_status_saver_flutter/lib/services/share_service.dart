import 'dart:io';

import 'package:share_plus/share_plus.dart';

import '../models/status_item.dart';

/// Handles sharing of single and multiple status files to other apps.
class ShareService {
  Future<void> shareSingle(StatusItem item) async {
    final path = item.displayPath;
    if (!File(path).existsSync()) {
      return;
    }

    final file = XFile(path);
    await Share.shareXFiles(
      [file],
      text: 'Shared via Status Saver',
    );
  }

  Future<void> shareMultiple(List<StatusItem> items) async {
    final files = items
        .map((e) => e.displayPath)
        .where((path) => File(path).existsSync())
        .map((path) => XFile(path))
        .toList();

    if (files.isEmpty) {
      return;
    }

    await Share.shareXFiles(
      files,
      text: 'Shared via Status Saver',
    );
  }
}