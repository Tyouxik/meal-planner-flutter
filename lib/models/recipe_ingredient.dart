class RecipeIngredient {
  final String id;
  final String recipeId;
  final String pantryIngredientId;
  final double quantity;
  final String unit;

  /// Resolved at display time from the pantry catalog (not stored).
  String? _resolvedName;

  String get resolvedName => _resolvedName ?? '';
  set resolvedName(String name) => _resolvedName = name;

  RecipeIngredient({
    required this.id,
    required this.recipeId,
    required this.pantryIngredientId,
    required this.quantity,
    required this.unit,
    String? resolvedName,
  }) : _resolvedName = resolvedName;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'recipe_id': recipeId,
      'pantry_ingredient_id': pantryIngredientId,
      'quantity': quantity,
      'unit': unit,
    };
  }

  factory RecipeIngredient.fromMap(Map<String, dynamic> map) {
    return RecipeIngredient(
      id: map['id'],
      recipeId: map['recipe_id'],
      pantryIngredientId: map['pantry_ingredient_id'],
      quantity: (map['quantity'] as num).toDouble(),
      unit: map['unit'],
      resolvedName: map['pantry_name'] as String?,
    );
  }
}
