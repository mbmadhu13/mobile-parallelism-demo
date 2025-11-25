import 'package:shared_preferences/shared_preferences.dart';

/// Persists IDs of favorite statuses (both originals and saved).
class FavoritesService {
  static const _keyFavorites = 'favorite_status_ids';

  Future<Set<String>> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyFavorites) ?? <String>[];
    return list.toSet();
  }

  Future<void> saveFavorites(Set<String> favorites) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyFavorites, favorites.toList());
  }
}