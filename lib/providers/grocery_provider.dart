import 'package:flutter/foundation.dart';
import '../db/database_helper.dart';
import '../models/grocery_item.dart';
import '../models/grocery_calculation_method.dart';

class GroceryProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<GroceryItem> _items = [];
  List<GroceryItem> get items => _items;

  Future<void> loadItems() async {
    _items = await _db.getGroceryItems();
    notifyListeners();
  }

  Future<void> generateFromWeek(
    DateTime weekStart, {
    GroceryCalculationMethod calculationMethod =
        GroceryCalculationMethod.proportional,
  }) async {
    await _db.generateGroceryList(
      weekStart,
      calculationMethod: calculationMethod,
    );
    await loadItems();
  }

  Future<void> toggleItem(String id, bool checked) async {
    await _db.toggleGroceryItem(id, checked);
    final index = _items.indexWhere((i) => i.id == id);
    if (index != -1) {
      _items[index].checked = checked;
      notifyListeners();
    }
  }

  Future<void> clearList() async {
    await _db.clearGroceryList();
    _items = [];
    notifyListeners();
  }

  Future<void> addItemsToGroceryList(List<GroceryItem> newItems) async {
    for (final item in newItems) {
      await _db.addGroceryItem(item);
    }
    await loadItems();
  }
}
