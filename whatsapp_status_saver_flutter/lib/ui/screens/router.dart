import 'package:flutter/material.dart';

import '../../models/status_item.dart';
import 'preview_screen.dart';

Route<dynamic>? onGenerateAppRoute(RouteSettings settings) {
  if (settings.name == '/preview') {
    final args = settings.arguments;
    if (args is Map) {
      final items = args['items'] as List<StatusItem>?;
      final index = args['index'] as int?;
      final fromSaved = args['fromSaved'] as bool? ?? false;

      if (items != null && index != null) {
        return MaterialPageRoute(
          builder: (_) => PreviewScreen(
            items: items,
            initialIndex: index,
            fromSaved: fromSaved,
          ),
        );
      }
    }
  }
  return null;
}