import 'meal_plan.dart';

class Template {
  final String id;
  final String name;
  final DateTime createdAt;

  Template({required this.id, required this.name, required this.createdAt});

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory Template.fromMap(Map<String, dynamic> map) {
    return Template(
      id: map['id'],
      name: map['name'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
    );
  }
}

class TemplateMeal {
  final String id;
  final String templateId;
  final int dayOfWeek;
  final String recipeId;
  final MealType mealType;
  final int servings;

  TemplateMeal({
    required this.id,
    required this.templateId,
    required this.dayOfWeek,
    required this.recipeId,
    required this.mealType,
    required this.servings,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'template_id': templateId,
      'day_of_week': dayOfWeek,
      'recipe_id': recipeId,
      'meal_type': mealType.index,
      'servings': servings,
    };
  }

  factory TemplateMeal.fromMap(Map<String, dynamic> map) {
    return TemplateMeal(
      id: map['id'],
      templateId: map['template_id'],
      dayOfWeek: map['day_of_week'],
      recipeId: map['recipe_id'],
      mealType: MealType.values[map['meal_type']],
      servings: map['servings'],
    );
  }
}
