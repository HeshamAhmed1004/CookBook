import 'package:shared_preferences/shared_preferences.dart';

/// Favorites stored locally with SharedPreferences.
///
/// Only meal ids are stored for now (`favorite_meal_ids`). That is
/// enough for the heart on the Details screen, and the Favorites
/// screen (Day 8) reads these ids back and loads each meal with
/// `ApiService.getMealById`.
class FavoritesService {
  static const String _key = 'favorite_meal_ids';

  Future<Set<String>> getFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key)?.toSet() ?? <String>{};
  }

  Future<bool> isFavorite(String mealId) async {
    final ids = await getFavoriteIds();
    return ids.contains(mealId);
  }

  /// Toggles the id and returns the new state: true = now a favorite.
  Future<bool> toggleFavorite(String mealId) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = await getFavoriteIds();
    final isNowFavorite = !ids.contains(mealId);
    if (isNowFavorite) {
      ids.add(mealId);
    } else {
      ids.remove(mealId);
    }
    await prefs.setStringList(_key, ids.toList());
    return isNowFavorite;
  }

  /// Removes one id. Used by the Favorites screen's swipe / bin button.
  /// Returns true if the id was actually saved before.
  Future<bool> removeFavorite(String mealId) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = await getFavoriteIds();
    final wasSaved = ids.remove(mealId);
    if (wasSaved) {
      await prefs.setStringList(_key, ids.toList());
    }
    return wasSaved;
  }
}
