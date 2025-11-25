import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/status_item.dart';
import '../services/favorites_service.dart';
import '../services/permission_service.dart';
import '../services/share_service.dart';
import '../services/status_service.dart';

final permissionServiceProvider = Provider<PermissionService>(
  (ref) => PermissionService(),
);

final statusServiceProvider = Provider<StatusService>(
  (ref) => StatusService(),
);

final favoritesServiceProvider = Provider<FavoritesService>(
  (ref) => FavoritesService(),
);

final shareServiceProvider = Provider<ShareService>(
  (ref) => ShareService(),
);

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, Set<String>>((ref) {
  final service = ref.read(favoritesServiceProvider);
  return FavoritesNotifier(service);
});

class FavoritesNotifier extends StateNotifier<Set<String>> {
  FavoritesNotifier(this._service) : super(<String>{}) {
    _load();
  }

  final FavoritesService _service;

  Future<void> _load() async {
    final favorites = await _service.loadFavorites();
    state = favorites;
  }

  Future<void> toggleFavorite(String id) async {
    final updated = Set<String>.from(state);
    if (!updated.remove(id)) {
      updated.add(id);
    }
    state = updated;
    await _service.saveFavorites(updated);
  }

  bool isFavorite(String id) => state.contains(id);
}

final statusesProvider =
    StateNotifierProvider<StatusesNotifier, AsyncValue<List<StatusItem>>>(
        (ref) {
  return StatusesNotifier(ref);
});

final savedStatusesProvider =
    StateNotifierProvider<SavedStatusesNotifier, AsyncValue<List<StatusItem>>>(
        (ref) {
  return SavedStatusesNotifier(ref);
});

class StatusesNotifier extends StateNotifier<AsyncValue<List<StatusItem>>> {
  StatusesNotifier(this._ref) : super(const AsyncValue.loading());

  final Ref _ref;

  Future<void> refresh({bool autoSave = false}) async {
    try {
      state = const AsyncValue.loading();

      final permissionService = _ref.read(permissionServiceProvider);
      final hasPermission = await permissionService.ensureStoragePermission();
      if (!hasPermission) {
        state = const AsyncValue.error(
          'Storage permission not granted',
          StackTrace.empty,
        );
        return;
      }

      final statusService = _ref.read(statusServiceProvider);

      if (autoSave) {
        await statusService.autoSaveNewStatuses();
      }

      final items = await statusService.loadCurrentStatuses();

      final favorites = _ref.read(favoritesProvider);
      final updated = items
          .map(
            (e) => e.copyWith(
              isFavorite: favorites.contains(e.id),
            ),
          )
          .toList();

      state = AsyncValue.data(updated);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  void applyFavorites(Set<String> favorites) {
    state.whenData((items) {
      final updated = items
          .map(
            (e) => e.copyWith(
              isFavorite: favorites.contains(e.id),
            ),
          )
          .toList();
      state = AsyncValue.data(updated);
    });
  }
}

class SavedStatusesNotifier
    extends StateNotifier<AsyncValue<List<StatusItem>>> {
  SavedStatusesNotifier(this._ref) : super(const AsyncValue.loading());

  final Ref _ref;

  Future<void> refresh() async {
    try {
      state = const AsyncValue.loading();

      final statusService = _ref.read(statusServiceProvider);
      final items = await statusService.loadSavedStatuses();

      final favorites = _ref.read(favoritesProvider);
      final updated = items
          .map(
            (e) => e.copyWith(
              isFavorite: favorites.contains(e.id),
            ),
          )
          .toList();

      state = AsyncValue.data(updated);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  void applyFavorites(Set<String> favorites) {
    state.whenData((items) {
      final updated = items
          .map(
            (e) => e.copyWith(
              isFavorite: favorites.contains(e.id),
            ),
          )
          .toList();
      state = AsyncValue.data(updated);
    });
  }
}