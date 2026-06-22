class Ingredient {
  final String id;
  final String recipeId;
  final String name;
  final double quantity;
  final String unit;

  Ingredient({
    required this.id,
    required this.recipeId,
    required this.name,
    required this.quantity,
    required this.unit,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'recipe_id': recipeId,
      'name': name,
      'quantity': quantity,
      'unit': unit,
    };
  }

  factory Ingredient.fromMap(Map<String, dynamic> map) {
    return Ingredient(
      id: map['id'],
      recipeId: map['recipe_id'],
      name: map['name'],
      quantity: map['quantity'],
      unit: map['unit'],
    );
  }
}
