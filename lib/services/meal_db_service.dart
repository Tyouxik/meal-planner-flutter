import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/units.dart';

class MealDbRecipe {
  final String id;
  final String name;
  final String? image;
  final String? category;
  final String? area;
  final String? instructions;
  final String sourceUrl;
  final List<MealDbIngredient> ingredients;

  MealDbRecipe({
    required this.id,
    required this.name,
    this.image,
    this.category,
    this.area,
    this.instructions,
    required this.sourceUrl,
    required this.ingredients,
  });
}

class MealDbIngredient {
  final String name;
  final double quantity;
  final String unit;

  MealDbIngredient({
    required this.name,
    required this.quantity,
    required this.unit,
  });
}

class MealDbService {
  static const String _baseUrl = 'https://www.themealdb.com/api/json/v1/1';

  /// Search recipes by query
  static Future<List<MealDbRecipe>> searchRecipes(String query) async {
    if (query.trim().isEmpty) {
      return [];
    }

    final uri = Uri.parse(
      '$_baseUrl/search.php?s=${Uri.encodeComponent(query)}',
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to search recipes: ${response.statusCode}');
    }

    final data = json.decode(response.body);
    final meals = data['meals'] as List?;

    if (meals == null) {
      return [];
    }

    return meals.map((m) => _parseMeal(m)).toList();
  }

  /// Get random recipes
  static Future<List<MealDbRecipe>> getRandomRecipes({int count = 10}) async {
    final recipes = <MealDbRecipe>[];

    // TheMealDB only supports one random at a time
    for (int i = 0; i < count; i++) {
      try {
        final uri = Uri.parse('$_baseUrl/random.php');
        final response = await http.get(uri);

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final meals = data['meals'] as List?;
          if (meals != null && meals.isNotEmpty) {
            recipes.add(_parseMeal(meals.first));
          }
        }
      } catch (_) {
        // Continue with other requests if one fails
      }
    }

    return recipes;
  }

  static MealDbRecipe _parseMeal(Map<String, dynamic> m) {
    // Extract ingredients (TheMealDB has 20 ingredient slots)
    final ingredients = <MealDbIngredient>[];
    for (int i = 1; i <= 20; i++) {
      final name = m['strIngredient$i'] as String?;
      final measure = m['strMeasure$i'] as String?;

      if (name != null && name.trim().isNotEmpty) {
        final parsed = _parseMeasure(measure ?? '');
        ingredients.add(
          MealDbIngredient(
            name: name.trim(),
            quantity: parsed['quantity'] ?? 1.0,
            unit: parsed['unit'] ?? 'piece',
          ),
        );
      }
    }

    return MealDbRecipe(
      id: m['idMeal'] as String,
      name: m['strMeal'] as String? ?? 'Unknown',
      image: m['strMealThumb'] as String?,
      category: m['strCategory'] as String?,
      area: m['strArea'] as String?,
      instructions: m['strInstructions'] as String?,
      sourceUrl: m['strSource'] as String? ?? 'https://www.themealdb.com',
      ingredients: ingredients,
    );
  }

  static Map<String, dynamic> _parseMeasure(String measure) {
    if (measure.trim().isEmpty) {
      return {'quantity': 1.0, 'unit': 'piece'};
    }

    // Try to extract number and unit
    final pattern = RegExp(r'^([\d.,/\s]+)?\s*(.*)$');
    final match = pattern.firstMatch(measure.trim());

    if (match != null) {
      final qtyStr = (match.group(1) ?? '1').trim();
      final unit = (match.group(2) ?? '').trim();

      double quantity = 1;
      if (qtyStr.isNotEmpty) {
        if (qtyStr.contains('/')) {
          final parts = qtyStr.split('/');
          if (parts.length == 2) {
            final num = double.tryParse(parts[0].trim());
            final denom = double.tryParse(parts[1].trim());
            if (num != null && denom != null && denom > 0) {
              quantity = num / denom;
            }
          }
        } else if (qtyStr.contains('-')) {
          // Handle ranges like "1-2" - take average
          final parts = qtyStr.split('-');
          if (parts.length == 2) {
            final low = double.tryParse(parts[0].trim()) ?? 1;
            final high = double.tryParse(parts[1].trim()) ?? low;
            quantity = (low + high) / 2;
          }
        } else {
          quantity = double.tryParse(qtyStr) ?? 1;
        }
      }

      return {
        'quantity': quantity,
        'unit': IngredientUnits.normalize(unit.isEmpty ? 'piece' : unit),
      };
    }

    return {'quantity': 1.0, 'unit': 'piece'};
  }
}

/// Helper to convert MealDB recipe to app's Recipe format
class MealDbToRecipeConverter {
  static Map<String, dynamic> convert(MealDbRecipe mealDbRecipe) {
    final ingredients = <Map<String, dynamic>>[];
    for (final ing in mealDbRecipe.ingredients) {
      ingredients.add({
        'name': ing.name,
        'quantity': ing.quantity,
        'unit': IngredientUnits.normalize(ing.unit),
      });
    }

    return {
      'name': mealDbRecipe.name,
      'servings': 4, // MealDB doesn't have servings, default to 4
      'instructions': mealDbRecipe.instructions,
      'sourceUrl': mealDbRecipe.sourceUrl,
      'totalTimeMinutes': null, // MealDB doesn't have timing
      'ingredients': ingredients,
    };
  }
}
