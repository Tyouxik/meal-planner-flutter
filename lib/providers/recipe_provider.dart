import 'package:flutter/foundation.dart';
import '../db/database_helper.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';

class RecipeProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<Recipe> _recipes = [];
  List<Recipe> get recipes => _recipes;

  Future<void> loadRecipes() async {
    _recipes = await _db.getAllRecipes();
    notifyListeners();
  }

  Future<void> addRecipe(
    Recipe recipe,
    List<RecipeIngredient> ingredients,
  ) async {
    await _db.insertRecipe(recipe, ingredients);
    await loadRecipes();
  }

  Future<void> updateRecipe(
    Recipe recipe,
    List<RecipeIngredient> ingredients,
  ) async {
    await _db.updateRecipe(recipe, ingredients);
    await loadRecipes();
  }

  Future<void> deleteRecipe(String id) async {
    await _db.deleteRecipe(id);
    await loadRecipes();
  }

  Future<List<RecipeIngredient>> getIngredients(String recipeId) async {
    return await _db.getIngredientsForRecipe(recipeId);
  }

  Recipe? getRecipeById(String id) {
    try {
      return _recipes.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }
}
