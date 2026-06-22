enum GroceryCalculationMethod { proportional, perRecipe }

extension GroceryCalculationMethodExtension on GroceryCalculationMethod {
  String get name {
    switch (this) {
      case GroceryCalculationMethod.proportional:
        return 'Proportional';
      case GroceryCalculationMethod.perRecipe:
        return 'Per recipe';
    }
  }

  String get description {
    switch (this) {
      case GroceryCalculationMethod.proportional:
        return 'Scale ingredients proportionally to servings needed';
      case GroceryCalculationMethod.perRecipe:
        return 'Round up to whole recipe batches';
    }
  }
}
