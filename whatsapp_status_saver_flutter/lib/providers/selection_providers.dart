import 'package:flutter_riverpod/flutter_riverpod.dart';

class SelectionNotifier extends StateNotifier<Set<String>> {
  SelectionNotifier() : super(<String>{});

  void toggle(String id) {
    final updated = Set<String>.from(state);
    if (!updated.remove(id)) {
      updated.add(id);
    }
    state = updated;
  }

  void clear() {
    state = <String>{};
  }

  void selectAll(Iterable<String> ids) {
    state = ids.toSet();
  }
}

final savedSelectionProvider =
    StateNotifierProvider<SelectionNotifier, Set<String>>(
  (ref) => SelectionNotifier(),
);

final favoritesSelectionProvider =
    StateNotifierProvider<SelectionNotifier, Set<String>>(
  (ref) => SelectionNotifier(),
);