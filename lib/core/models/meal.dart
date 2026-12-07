/// Full meal from TheMealDB `search.php` / `lookup.php` / `random.php`.
///
/// The tricky part is the ingredients: the API does not return a list.
/// It returns `strIngredient1`..`strIngredient20` with matching
/// `strMeasure1`..`strMeasure20`. Loop 1-20 and skip empty ones.
class Meal {
  final String id;
  final String name;
  final String thumbnail;
  final String category;
  final String area;
  final String instructions;
  final String? youtube;
  final List<String> ingredients; // e.g. "Chicken - 500g"

  const Meal({
    required this.id,
    required this.name,
    required this.thumbnail,
    required this.category,
    required this.area,
    required this.instructions,
    required this.youtube,
    required this.ingredients,
  });

  factory Meal.fromJson(Map<String, dynamic> json) {
    final ingredients = <String>[];
    for (var i = 1; i <= 20; i++) {
      final ingredient = (json['strIngredient$i'] ?? '').toString().trim();
      final measure = (json['strMeasure$i'] ?? '').toString().trim();
      if (ingredient.isNotEmpty) {
        ingredients.add(measure.isEmpty ? ingredient : '$ingredient - $measure');
      }
    }

    return Meal(
      id: (json['idMeal'] ?? '').toString(),
      name: (json['strMeal'] ?? '').toString(),
      thumbnail: (json['strMealThumb'] ?? '').toString(),
      category: (json['strCategory'] ?? '').toString(),
      area: (json['strArea'] ?? '').toString(),
      instructions: (json['strInstructions'] ?? '').toString(),
      youtube: (json['strYoutube'] as String?)?.trim().isEmpty == true
          ? null
          : json['strYoutube'] as String?,
      ingredients: ingredients,
    );
  }
}

/// Lightweight meal from `filter.php` — it returns ONLY id, name, image.
/// Call [ApiService.getMealById] with [id] for ingredients/instructions.
class MealSummary {
  final String id;
  final String name;
  final String thumbnail;

  const MealSummary({
    required this.id,
    required this.name,
    required this.thumbnail,
  });

  factory MealSummary.fromJson(Map<String, dynamic> json) {
    return MealSummary(
      id: (json['idMeal'] ?? '').toString(),
      name: (json['strMeal'] ?? '').toString(),
      thumbnail: (json['strMealThumb'] ?? '').toString(),
    );
  }
}
