import 'package:cook_book/core/constants.dart';
import 'package:cook_book/core/models/category.dart';
import 'package:cook_book/core/models/meal.dart';
import 'package:dio/dio.dart';

/// All TheMealDB calls. Returns models, throws on error.
/// Test key `1` is free with no signup — fine for learning.
/// A paid supporter key (£10 lifetime) is only needed for a public release.
class ApiService {
  ApiService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: ApiConstants.baseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ));

  final Dio _dio;

  Future<List<Category>> getCategories() async {
    final json = await _get('categories.php');
    final list = json['categories'] as List<dynamic>? ?? [];
    return list
        .map((e) => Category.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Meal>> searchMeals(String query) async {
    final json = await _get('search.php', queryParameters: {'s': query});
    return _parseMeals(json);
  }

  /// Full details for one meal — use this after `filter.php`,
  /// which only gives id + name + image.
  Future<Meal?> getMealById(String id) async {
    final json = await _get('lookup.php', queryParameters: {'i': id});
    final meals = _parseMeals(json);
    return meals.isEmpty ? null : meals.first;
  }

  Future<Meal?> getRandomMeal() async {
    final json = await _get('random.php');
    final meals = _parseMeals(json);
    return meals.isEmpty ? null : meals.first;
  }

  Future<List<MealSummary>> getMealsByCategory(String category) async {
    final json = await _get('filter.php', queryParameters: {'c': category});
    final list = json['meals'] as List<dynamic>? ?? [];
    return list
        .map((e) => MealSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  List<Meal> _parseMeals(Map<String, dynamic> json) {
    // TheMealDB returns `"meals": null` when nothing matches — not an error.
    final list = json['meals'] as List<dynamic>? ?? [];
    return list
        .map((e) => Meal.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> _get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
      );
      // Dio already decodes JSON into a Map — no jsonDecode needed.
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception(
          'TheMealDB request failed: ${e.response?.statusCode ?? e.message} for $path');
    }
  }
}