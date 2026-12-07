import 'package:cached_network_image/cached_network_image.dart';
import 'package:cook_book/core/api_service.dart';
import 'package:cook_book/core/favorites_service.dart';
import 'package:cook_book/core/models/meal.dart';
import 'package:flutter/material.dart';

import 'meal_details_screen.dart';

/// Day 8 — Favorites screen.
///
/// Reads only the meal ids saved by [FavoritesService] (the heart on
/// the Details screen saves just the id), then loads each full meal
/// with [ApiService.getMealById] — the same call Details uses, because
/// the ids alone have no name, photo or category.
///
/// Tap a meal to open its Details screen; swipe it left or tap the
/// bin to remove it. Coming back from Details reloads the list, so
/// un-favoriting a meal there removes it here too.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final ApiService _api = ApiService();
  final FavoritesService _favorites = FavoritesService();

  Future<List<Meal>>? _favoritesFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _favoritesFuture = _fetchFavorites();
    });
  }

  Future<List<Meal>> _fetchFavorites() async {
    final ids = await _favorites.getFavoriteIds();
    if (ids.isEmpty) return <Meal>[];
    // Load all saved meals in parallel, then drop any that no longer load.
    final meals = await Future.wait(
      ids.map((id) => _api.getMealById(id)),
    );
    return meals.whereType<Meal>().toList();
  }

  Future<void> _openMeal(Meal meal) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MealDetailsScreen(
          mealId: meal.id,
          mealName: meal.name,
        ),
      ),
    );
    // The heart may have been toggled off in Details — reload.
    if (!mounted) return;
    _load();
  }

  Future<void> _remove(Meal meal) async {
    await _favorites.removeFavorite(meal.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Removed from favorites')),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorites'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _load,
          ),
        ],
      ),
      body: FutureBuilder<List<Meal>>(
        future: _favoritesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 40),
                  const SizedBox(height: 8),
                  const Text('Could not load your favorites.'),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _load,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          final meals = snapshot.data ?? [];
          if (meals.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.favorite_border, size: 64),
                  const SizedBox(height: 16),
                  const Text('No favorites yet'),
                  const SizedBox(height: 8),
                  const Text(
                    'Tap the heart on any meal to save it here.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Browse recipes'),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: meals.length,
            itemBuilder: (context, index) {
              final meal = meals[index];
              return Dismissible(
                key: ValueKey(meal.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: Colors.red,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) => _remove(meal),
                child: Card(
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl: meal.thumbnail,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => const SizedBox(
                          width: 56,
                          height: 56,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        errorWidget: (context, url, error) =>
                            const Icon(Icons.broken_image),
                      ),
                    ),
                    title: Text(meal.name),
                    subtitle: Text('${meal.category} • ${meal.area}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Remove from favorites',
                      onPressed: () => _remove(meal),
                    ),
                    onTap: () => _openMeal(meal),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
