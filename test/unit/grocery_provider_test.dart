import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/providers/grocery_provider.dart';
import 'package:meal_planner/models/grocery_item.dart';
import 'package:meal_planner/models/grocery_calculation_method.dart';

void main() {
  group('GroceryProvider', () {
    late GroceryProvider provider;

    setUp(() {
      provider = GroceryProvider();
    });

    test('initial state has empty items list', () {
      expect(provider.items, isEmpty);
    });

    test('items getter returns list', () {
      expect(provider.items, isA<List<GroceryItem>>());
    });
  });

  group('GroceryItem Model', () {
    test('GroceryItem.fromMap creates GroceryItem correctly', () {
      final map = {
        'id': 'item-1',
        'name': 'Milk',
        'quantity': 2.0,
        'unit': 'liters',
        'checked': 1,
      };

      final item = GroceryItem.fromMap(map);

      expect(item.id, equals('item-1'));
      expect(item.name, equals('Milk'));
      expect(item.quantity, equals(2.0));
      expect(item.unit, equals('liters'));
      expect(item.checked, isTrue);
    });

    test('GroceryItem.fromMap handles unchecked item', () {
      final map = {
        'id': 'item-1',
        'name': 'Milk',
        'quantity': 2.0,
        'unit': 'liters',
        'checked': 0,
      };

      final item = GroceryItem.fromMap(map);

      expect(item.checked, isFalse);
    });

    test('GroceryItem.toMap converts to map correctly', () {
      final item = GroceryItem(
        id: 'item-1',
        name: 'Milk',
        quantity: 2.0,
        unit: 'liters',
        checked: true,
      );

      final map = item.toMap();

      expect(map['id'], equals('item-1'));
      expect(map['name'], equals('Milk'));
      expect(map['quantity'], equals(2.0));
      expect(map['unit'], equals('liters'));
      expect(map['checked'], equals(1));
    });

    test('GroceryItem.toMap handles unchecked item', () {
      final item = GroceryItem(
        id: 'item-1',
        name: 'Milk',
        quantity: 2.0,
        unit: 'liters',
        checked: false,
      );

      final map = item.toMap();

      expect(map['checked'], equals(0));
    });
  });

  group('GroceryCalculationMethod', () {
    test('enum has correct values', () {
      expect(GroceryCalculationMethod.values.length, equals(2));
      expect(GroceryCalculationMethod.proportional.index, equals(0));
      expect(GroceryCalculationMethod.perRecipe.index, equals(1));
    });

    test('extension returns correct name for proportional', () {
      expect(
        GroceryCalculationMethod.proportional.name,
        equals('Proportional'),
      );
    });

    test('extension returns correct name for perRecipe', () {
      expect(GroceryCalculationMethod.perRecipe.name, equals('Per recipe'));
    });

    test('extension returns correct description for proportional', () {
      expect(
        GroceryCalculationMethod.proportional.description,
        equals('Scale ingredients proportionally to servings needed'),
      );
    });

    test('extension returns correct description for perRecipe', () {
      expect(
        GroceryCalculationMethod.perRecipe.description,
        equals('Round up to whole recipe batches'),
      );
    });
  });
}
