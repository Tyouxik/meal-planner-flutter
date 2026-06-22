class IngredientUnits {
  static const List<String> volume = ['tsp', 'tbsp', 'cup', 'ml', 'l', 'fl oz'];

  static const List<String> weight = ['g', 'kg', 'oz', 'lb'];

  static const List<String> count = [
    'piece',
    'clove',
    'slice',
    'can',
    'bunch',
    'pinch',
    'handful',
  ];

  static const List<String> other = ['whole', 'large', 'medium', 'small'];

  static List<String> get all => [...volume, ...weight, ...count, ...other];

  static String normalize(String input) {
    final lower = input.toLowerCase().trim();
    switch (lower) {
      case 'teaspoon':
      case 'teaspoons':
        return 'tsp';
      case 'tablespoon':
      case 'tablespoons':
        return 'tbsp';
      case 'cups':
        return 'cup';
      case 'ounces':
        return 'oz';
      case 'pound':
      case 'pounds':
        return 'lb';
      case 'gram':
      case 'grams':
        return 'g';
      case 'kilogram':
      case 'kilograms':
        return 'kg';
      case 'milliliter':
      case 'milliliters':
        return 'ml';
      case 'liter':
      case 'liters':
        return 'l';
      case 'piece':
      case 'pieces':
      case 'pcs':
        return 'piece';
      case 'cloves':
        return 'clove';
      case 'slices':
        return 'slice';
      default:
        // Check if it's already in our list
        if (all.contains(lower)) return lower;
        return 'piece';
    }
  }
}
