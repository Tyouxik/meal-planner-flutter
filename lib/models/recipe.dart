class Recipe {
  final String id;
  final String name;
  final String? instructions;
  final String? sourceUrl;
  final int servings;
  final int? prepTimeMinutes;
  final int? cookTimeMinutes;
  final int? totalTimeMinutes;
  final DateTime createdAt;

  Recipe({
    required this.id,
    required this.name,
    this.instructions,
    this.sourceUrl,
    required this.servings,
    this.prepTimeMinutes,
    this.cookTimeMinutes,
    this.totalTimeMinutes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'instructions': instructions,
      'source_url': sourceUrl,
      'servings': servings,
      'prep_time_minutes': prepTimeMinutes,
      'cook_time_minutes': cookTimeMinutes,
      'total_time_minutes': totalTimeMinutes,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory Recipe.fromMap(Map<String, dynamic> map) {
    return Recipe(
      id: map['id'],
      name: map['name'],
      instructions: map['instructions'],
      sourceUrl: map['source_url'],
      servings: map['servings'],
      prepTimeMinutes: map['prep_time_minutes'],
      cookTimeMinutes: map['cook_time_minutes'],
      totalTimeMinutes: map['total_time_minutes'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
    );
  }
}
