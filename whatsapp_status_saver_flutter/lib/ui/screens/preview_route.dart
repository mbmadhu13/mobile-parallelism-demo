import 'package:flutter/material.dart';

import '../../models/status_item.dart';
import 'preview_screen.dart';

/// Helper route to be used with Navigator.pushNamed for previewing statuses.
/// This keeps argument parsing in one place.
class PreviewRoute extends MaterialPageRoute<void> {
  PreviewRoute({
    required List<StatusItem> items,
    required int initialIndex,
    required bool fromSaved,
  }) : super(
          builder: (context) => PreviewScreen(
            items: items,
            initialIndex: initialIndex,
            fromSaved: fromSaved,
          ),
        );
}