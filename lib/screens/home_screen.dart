import 'package:cached_network_image/cached_network_image.dart';
import 'package:cook_book/core/api_service.dart';
import 'package:cook_book/core/models/category.dart';
import 'package:cook_book/core/models/meal.dart';
import 'package:cook_book/screens/favorites_screen.dart';
import 'package:cook_book/screens/meal_details_screen.dart';
import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../widgets/category_chip.dart';
import '../widgets/meal_card.dart';

/// Day 3–4 — Home screen.
///
/// Greeting + search, "Recipe of the Day" (random.php), horizontal
/// categories, and a meal grid for the selected category (filter.php).
///
/// Uses FutureBuilder on purpose: no Riverpod/provider yet, so the
/// async + loading / error / empty pattern is visible in one file.
/// Meal Details is Day 5–6, so tapping a meal shows a SnackBar for now.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _searchController = TextEditingController();

  Future<List<Category>>? _categoriesFuture;
  Future<Meal?>? _randomFuture;
  Future<List<MealSummary>>? _categoryMealsFuture;
  Future<List<Meal>>? _searchFuture;

  String _selectedCategory = 'Beef';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadAll() {
    setState(() {
      _categoriesFuture = _api.getCategories();
      _randomFuture = _api.getRandomMeal();
      _categoryMealsFuture = _api.getMealsByCategory(_selectedCategory);
      _searchFuture = null;
      _searchQuery = '';
    });
  }

  void _selectCategory(String name) {
    setState(() {
      _selectedCategory = name;
      _categoryMealsFuture = _api.getMealsByCategory(name);
      // Leaving search mode when a category is picked.
      _searchQuery = '';
      _searchFuture = null;
      _searchController.clear();
    });
  }

  void _search(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _searchQuery = '';
        _searchFuture = null;
      });
      return;
    }
    setState(() {
      _searchQuery = trimmed;
      _searchFuture = _api.searchMeals(trimmed);
    });
  }

  void _onMealTap(MealSummary meal) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => MealDetailsScreen(
        mealId: meal.id,
        mealName: meal.name,
      ),
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    final isSearching = _searchQuery.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CookBook'),
        backgroundColor: AppColors.background,
        actions: [
  IconButton(
    icon: const Icon(Icons.favorite),
    tooltip: 'Favorites',
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const FavoritesScreen(),
        ),
      );
    },
  ),
],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What would you like\nto cook today?',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: 'Search recipes… e.g. chicken',
                prefixIcon: const Icon(Icons.search),
                suffixIcon:
                    isSearching
                        ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _search('');
                          },
                        )
                        : null,
                filled: true,
                fillColor: AppColors.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (isSearching)
              _buildSearchResults()
            else ...[
              _buildRandomMeal(),
              const SizedBox(height: 24),
              _buildCategories(),
              const SizedBox(height: 24),
              Text(
                _selectedCategory,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _buildCategoryMeals(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRandomMeal() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          mainAxisSize: MainAxisSize.max,
          children: [
            Text(
              'Meal of the Day',
              style: Theme.of(context).textTheme.titleLarge,
            ),

            TextButton.icon(
              onPressed: () {
                setState(() {
                  _randomFuture = _api.getRandomMeal();
                });
              },
              icon: const Icon(Icons.casino),
              label: const Text('Surprise me'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FutureBuilder<Meal?>(
          future: _randomFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return _errorView('Could not load the recipe of the day.', () {
                setState(() {
                  _randomFuture = _api.getRandomMeal();
                });
              });
            }
            final meal = snapshot.data;
            if (meal == null) {
              return const Text('No recipe found. Try again.');
            }
            return Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap:
                    () => _onMealTap(
                      MealSummary(
                        id: meal.id,
                        name: meal.name,
                        thumbnail: meal.thumbnail,
                      ),
                    ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CachedNetworkImage(
                      imageUrl: meal.thumbnail,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) => const SizedBox(
                            height: 180,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                      errorWidget:
                          (context, url, error) => const SizedBox(
                            height: 180,
                            child: Center(child: Icon(Icons.broken_image)),
                          ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            meal.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text('${meal.category} • ${meal.area}'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCategories() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Categories', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        SizedBox(
          height: 110,
          child: FutureBuilder<List<Category>>(
            future: _categoriesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return _errorView('Could not load categories.', _loadAll);
              }
              final categories = snapshot.data ?? [];
              if (categories.isEmpty) {
                return const Text('No categories found.');
              }
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemBuilder: (context, index) {
                  final category = categories[index];
                  return CategoryChip(
                    category: category,
                    isSelected: category.name == _selectedCategory,
                    onTap: () => _selectCategory(category.name),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryMeals() {
    return FutureBuilder<List<MealSummary>>(
      future: _categoryMealsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return _errorView(
            'Could not load $_selectedCategory meals.',
            () => _selectCategory(_selectedCategory),
          );
        }
        final meals = snapshot.data ?? [];
        if (meals.isEmpty) {
          return Text('No meals found in $_selectedCategory.');
        }
        return _mealGrid(meals);
      },
    );
  }

  Widget _buildSearchResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Results for "$_searchQuery"',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<Meal>>(
          future: _searchFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return _errorView(
                'Search failed. Check your connection.',
                () => _search(_searchQuery),
              );
            }
            final meals = snapshot.data ?? [];
            if (meals.isEmpty) {
              return Text('No meals found for "$_searchQuery".');
            }
            return _mealGrid(
              meals
                  .map(
                    (m) => MealSummary(
                      id: m.id,
                      name: m.name,
                      thumbnail: m.thumbnail,
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _mealGrid(List<MealSummary> meals) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.8,
      ),
      itemCount: meals.length,
      itemBuilder: (context, index) {
        final meal = meals[index];
        return MealCard(meal: meal, onTap: () => _onMealTap(meal));
      },
    );
  }

  Widget _errorView(String message, VoidCallback onRetry) {
    return Column(
      children: [
        const Icon(Icons.error_outline, size: 40),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    );
  }
}
