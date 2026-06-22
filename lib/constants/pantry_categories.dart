class PantryIngredientCategory {
  static const List<String> aisles = [
    'produce',
    'dairy',
    'meat',
    'seafood',
    'frozen',
    'baking',
    'spices',
    'grains',
    'canned',
    'condiments',
    'oils',
    'beverages',
    'other',
  ];

  static const List<String> cuisines = [
    'italian',
    'mexican',
    'asian',
    'indian',
    'american',
    'french',
    'mediterranean',
    'middle-eastern',
    'other',
  ];

  static String defaultAisle() => 'other';
  static String defaultCuisine() => 'other';
}
