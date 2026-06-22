class PantryIngredient {
  final String id;
  final String name;
  final List<String> categories;
  final DateTime createdAt;

  PantryIngredient({
    required this.id,
    required this.name,
    required this.categories,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'categories': categories.join(','),
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory PantryIngredient.fromMap(Map<String, dynamic> map) {
    final categoriesRaw = map['categories'] as String? ?? '';
    return PantryIngredient(
      id: map['id'],
      name: map['name'],
      categories: categoriesRaw.isEmpty
          ? []
          : categoriesRaw.split(',').map((s) => s.trim()).toList(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
    );
  }

  PantryIngredient copyWith({
    String? id,
    String? name,
    List<String>? categories,
    DateTime? createdAt,
  }) {
    return PantryIngredient(
      id: id ?? this.id,
      name: name ?? this.name,
      categories: categories ?? this.categories,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
