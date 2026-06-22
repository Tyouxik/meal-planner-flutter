import 'package:flutter/foundation.dart';
import '../db/database_helper.dart';
import '../models/pantry_ingredient.dart';

class PantryProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<PantryIngredient> _ingredients = [];
  List<PantryIngredient> get ingredients => _ingredients;

  Future<void> loadIngredients() async {
    _ingredients = await _db.getAllPantryIngredients();
    notifyListeners();
  }

  Future<PantryIngredient?> findByName(String name) async {
    return await _db.findPantryIngredientByName(name);
  }

  Future<List<PantryIngredient>> search(String query) async {
    if (query.isEmpty) return _ingredients;
    return await _db.searchPantryIngredients(query);
  }

  Future<bool> exists(String name) async {
    return await _db.pantryIngredientExists(name);
  }

  Future<PantryIngredient> addIngredient(PantryIngredient ingredient) async {
    final added = await _db.insertPantryIngredient(ingredient);
    _ingredients.add(added);
    _ingredients.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    notifyListeners();
    return added;
  }

  Future<void> updateIngredient(PantryIngredient ingredient) async {
    await _db.updatePantryIngredient(ingredient);
    final index = _ingredients.indexWhere((i) => i.id == ingredient.id);
    if (index != -1) {
      _ingredients[index] = ingredient;
      notifyListeners();
    }
  }

  Future<void> deleteIngredient(String id) async {
    await _db.deletePantryIngredient(id);
    _ingredients.removeWhere((i) => i.id == id);
    notifyListeners();
  }
}
