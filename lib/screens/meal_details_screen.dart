import 'package:cached_network_image/cached_network_image.dart';
import 'package:cook_book/core/api_service.dart';
import 'package:cook_book/core/favorites_service.dart';
import 'package:cook_book/core/models/meal.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';


/// Day 5–6 — Meal Details screen.
///
/// Loads the full meal with [ApiService.getMealById] — this is the
/// call you need after `filter.php`, which only gives id + name +
/// image. Shows the big photo, category + area chips, the ingredients
/// list (already built by `Meal.fromJson`, looping 1–20), numbered
/// instructions, a YouTube button, and a favorite heart.
///
/// The heart saves only the meal id in SharedPreferences for now.
/// The Favorites screen (Day 8) will read those ids back.
class MealDetailsScreen extends StatefulWidget {
  const MealDetailsScreen({
    super.key,
    required this.mealId,
    this.mealName,
  });

  /// The `idMeal` from the Home grid / search results.
  final String mealId;

  /// Shown in the AppBar while the full meal is loading.
  final String? mealName;

  @override
  State<MealDetailsScreen> createState() => _MealDetailsScreenState();
}

class _MealDetailsScreenState extends State<MealDetailsScreen> {
  final ApiService _api = ApiService();
  final FavoritesService _favorites = FavoritesService();

  Future<Meal?>? _mealFuture;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _mealFuture = _api.getMealById(widget.mealId);
    _loadFavorite();
  }

  Future<void> _loadFavorite() async {
    final isFavorite = await _favorites.isFavorite(widget.mealId);
    if (!mounted) return;
    setState(() => _isFavorite = isFavorite);
  }

  Future<void> _toggleFavorite() async {
    final isFavorite = await _favorites.toggleFavorite(widget.mealId);
    if (!mounted) return;
    setState(() => _isFavorite = isFavorite);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite ? 'Added to favorites' : 'Removed from favorites',
        ),
      ),
    );
  }

  void _reload() {
    setState(() {
      _mealFuture = _api.getMealById(widget.mealId);
    });
  }

  Future<void> _openYoutube(String url) async {
    final uri = Uri.parse(url);
    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open YouTube')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.mealName ?? 'Meal Details'),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? Colors.red : null,
            ),
            tooltip: _isFavorite ? 'Remove from favorites' : 'Add to favorites',
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: FutureBuilder<Meal?>(
        future: _mealFuture,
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
                  const Text('Could not load this meal.'),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _reload,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          final meal = snapshot.data;
          if (meal == null) {
            return const Center(child: Text('Meal not found.'));
          }
          return _buildMeal(meal);
        },
      ),
    );
  }

  Widget _buildMeal(Meal meal) {
    // Instructions come back as one long string with \r\n line breaks.
    // Split them into steps and drop the blank lines.
    final steps = meal.instructions
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CachedNetworkImage(
            imageUrl: meal.thumbnail,
            height: 260,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (context, url) => const SizedBox(
              height: 260,
              child: Center(child: CircularProgressIndicator()),
            ),
            errorWidget: (context, url, error) => const SizedBox(
              height: 260,
              child: Center(child: Icon(Icons.broken_image, size: 40)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meal.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text(meal.category)),
                    Chip(label: Text(meal.area)),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Ingredients (${meal.ingredients.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                // Each entry is already "Ingredient - measure",
                // e.g. "Chicken - 500g", built by Meal.fromJson.
                ...meal.ingredients.map(
                  (ingredient) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('•  '),
                        Expanded(child: Text(ingredient)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Instructions',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                ...steps.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.key + 1}.  ',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Expanded(child: Text(entry.value)),
                      ],
                    ),
                  ),
                ),
                if (meal.youtube != null) ...[
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _openYoutube(meal.youtube!),
                      icon: const Icon(Icons.play_circle_outline),
                      label: const Text('Watch on YouTube'),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
