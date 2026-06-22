class GroceryItem {
  final String id;
  final String name;
  final double quantity;
  final String unit;
  bool checked;
  final String? pantryIngredientId;

  GroceryItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    this.checked = false,
    this.pantryIngredientId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'unit': unit,
      'checked': checked ? 1 : 0,
      'pantry_ingredient_id': pantryIngredientId,
    };
  }

  factory GroceryItem.fromMap(Map<String, dynamic> map) {
    return GroceryItem(
      id: map['id'],
      name: map['name'],
      quantity: (map['quantity'] as num).toDouble(),
      unit: map['unit'],
      checked: map['checked'] == 1,
      pantryIngredientId: map['pantry_ingredient_id'] as String?,
    );
  }
}
