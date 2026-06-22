class MealPlan {
  final String id;
  final String recipeId;
  final DateTime date;
  final MealType mealType;
  final int servings;

  MealPlan({
    required this.id,
    required this.recipeId,
    required this.date,
    required this.mealType,
    this.servings = 1,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'recipe_id': recipeId,
      'date': date.toIso8601String().split('T')[0],
      'meal_type': mealType.index,
      'servings': servings,
    };
  }

  factory MealPlan.fromMap(Map<String, dynamic> map) {
    return MealPlan(
      id: map['id'],
      recipeId: map['recipe_id'],
      date: DateTime.parse(map['date']),
      mealType: MealType.values[map['meal_type']],
      servings: map['servings'] as int? ?? 1,
    );
  }
}

enum MealType { breakfast, lunch, dinner }

extension MealTypeLabel on MealType {
  String get label {
    switch (this) {
      case MealType.breakfast:
        return 'Breakfast';
      case MealType.lunch:
        return 'Lunch';
      case MealType.dinner:
        return 'Dinner';
    }
  }
}
