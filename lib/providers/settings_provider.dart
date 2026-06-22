import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/grocery_calculation_method.dart';

class SettingsProvider extends ChangeNotifier {
  static const _householdSizeKey = 'household_size';
  static const _groceryCalculationMethodKey = 'grocery_calculation_method';

  int _householdSize = 1;
  int get householdSize => _householdSize;

  GroceryCalculationMethod _groceryCalculationMethod =
      GroceryCalculationMethod.proportional;
  GroceryCalculationMethod get groceryCalculationMethod =>
      _groceryCalculationMethod;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _householdSize = prefs.getInt(_householdSizeKey) ?? 1;
    _groceryCalculationMethod =
        GroceryCalculationMethod.values[prefs.getInt(
              _groceryCalculationMethodKey,
            ) ??
            GroceryCalculationMethod.proportional.index];
    notifyListeners();
  }

  Future<void> setHouseholdSize(int size) async {
    if (size < 1) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_householdSizeKey, size);
    _householdSize = size;
    notifyListeners();
  }

  Future<void> setGroceryCalculationMethod(
    GroceryCalculationMethod method,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_groceryCalculationMethodKey, method.index);
    _groceryCalculationMethod = method;
    notifyListeners();
  }
}
