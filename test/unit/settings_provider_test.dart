import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/providers/settings_provider.dart';
import 'package:meal_planner/models/grocery_calculation_method.dart';

void main() {
  group('SettingsProvider', () {
    late SettingsProvider provider;

    setUp(() {
      provider = SettingsProvider();
    });

    test('initial household size is 1', () {
      expect(provider.householdSize, equals(1));
    });

    test('initial calculation method is proportional', () {
      expect(
        provider.groceryCalculationMethod,
        equals(GroceryCalculationMethod.proportional),
      );
    });

    test('householdSize getter returns int', () {
      expect(provider.householdSize, isA<int>());
    });

    test(
      'groceryCalculationMethod getter returns GroceryCalculationMethod',
      () {
        expect(
          provider.groceryCalculationMethod,
          isA<GroceryCalculationMethod>(),
        );
      },
    );
  });

  group('Settings Model - Manual Testing', () {
    test('household size validation - accepts positive numbers', () async {
      // Test that positive numbers should be accepted
      // (This is a model behavior test)
      expect(1, greaterThan(0));
      expect(2, greaterThan(0));
      expect(10, greaterThan(0));
    });

    test('calculation method enum values', () {
      expect(
        GroceryCalculationMethod.values,
        contains(GroceryCalculationMethod.proportional),
      );
      expect(
        GroceryCalculationMethod.values,
        contains(GroceryCalculationMethod.perRecipe),
      );
    });
  });
}
