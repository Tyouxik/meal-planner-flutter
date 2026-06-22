import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:uuid/uuid.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';
import '../models/pantry_ingredient.dart';
import '../models/meal_plan.dart';
import '../models/grocery_item.dart';
import '../models/grocery_calculation_method.dart';
import '../models/template.dart';
import '../constants/pantry_seed.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('meal_planner.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 6,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE recipes ADD COLUMN source_url TEXT');
    }
    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE recipes ADD COLUMN prep_time_minutes INTEGER',
      );
      await db.execute(
        'ALTER TABLE recipes ADD COLUMN cook_time_minutes INTEGER',
      );
      await db.execute(
        'ALTER TABLE recipes ADD COLUMN total_time_minutes INTEGER',
      );
    }
    if (oldVersion < 4) {
      await db.execute(
        'ALTER TABLE meal_plans ADD COLUMN servings INTEGER NOT NULL DEFAULT 1',
      );
    }
    if (oldVersion < 5) {
      await db.execute('''
        CREATE TABLE templates (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE template_meals (
          id TEXT PRIMARY KEY,
          template_id TEXT NOT NULL,
          day_of_week INTEGER NOT NULL,
          recipe_id TEXT NOT NULL,
          meal_type INTEGER NOT NULL,
          servings INTEGER NOT NULL,
          FOREIGN KEY (template_id) REFERENCES templates (id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 6) {
      await _addPantryTables(db);
      await _seedPantryIfEmpty(db);
      await _migrateExistingIngredients(db);
      // Add pantry_ingredient_id to grocery_items
      await db.execute(
        'ALTER TABLE grocery_items ADD COLUMN pantry_ingredient_id TEXT',
      );
    }
  }

  Future<void> _addPantryTables(Database db) async {
    await db.execute('''
      CREATE TABLE pantry_ingredients (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        categories TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE recipe_ingredients (
        id TEXT PRIMARY KEY,
        recipe_id TEXT NOT NULL,
        pantry_ingredient_id TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL,
        FOREIGN KEY (recipe_id) REFERENCES recipes (id) ON DELETE CASCADE,
        FOREIGN KEY (pantry_ingredient_id) REFERENCES pantry_ingredients (id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_recipe_ingredients_recipe ON recipe_ingredients (recipe_id)',
    );
    await db.execute(
      'CREATE INDEX idx_recipe_ingredients_pantry ON recipe_ingredients (pantry_ingredient_id)',
    );
  }

  Future<void> _seedPantryIfEmpty(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM pantry_ingredients'),
    );
    if (count == null || count == 0) {
      final batch = db.batch();
      for (final ingredient in seedPantryIngredients) {
        batch.insert('pantry_ingredients', ingredient.toMap());
      }
      await batch.commit(noResult: true);
    }
  }

  Future<void> _migrateExistingIngredients(Database db) async {
    // Get existing free-text ingredients
    final oldIngredients = await db.rawQuery(
      'SELECT id, recipe_id, name, quantity, unit FROM ingredients',
    );
    if (oldIngredients.isEmpty) return;

    final uuid = const Uuid();
    final now = DateTime.now();
    final Set<String> migratedPantryNames = {};
    final List<Map<String, dynamic>> recipeIngredientRows = [];

    for (final row in oldIngredients) {
      final name = (row['name'] as String).trim();
      final nameLower = name.toLowerCase();

      // Look for existing pantry ingredient with matching name
      var pantryId = await _findPantryIngredientId(db, nameLower);

      if (pantryId == null) {
        // Insert as a new pantry ingredient
        if (!migratedPantryNames.contains(nameLower)) {
          migratedPantryNames.add(nameLower);
          pantryId = uuid.v4();
          await db.insert('pantry_ingredients', {
            'id': pantryId,
            'name': name,
            'categories': '',
            'created_at': now.millisecondsSinceEpoch,
          });
        } else {
          // Already created a pantry entry for this name in a previous row
          pantryId = await _findPantryIngredientId(db, nameLower);
        }
      }

      if (pantryId != null) {
        recipeIngredientRows.add({
          'id': uuid.v4(),
          'recipe_id': row['recipe_id'],
          'pantry_ingredient_id': pantryId,
          'quantity': row['quantity'],
          'unit': row['unit'],
        });
      }
    }

    // Batch insert recipe_ingredients
    if (recipeIngredientRows.isNotEmpty) {
      final batch = db.batch();
      for (final row in recipeIngredientRows) {
        batch.insert('recipe_ingredients', row);
      }
      await batch.commit(noResult: true);
    }

    // Drop old ingredients table and index
    await db.execute('DROP INDEX IF EXISTS idx_ingredients_recipe');
    await db.execute('DROP TABLE IF EXISTS ingredients');
  }

  Future<String?> _findPantryIngredientId(Database db, String nameLower) async {
    final result = await db.rawQuery(
      'SELECT id FROM pantry_ingredients WHERE LOWER(name) = ? LIMIT 1',
      [nameLower],
    );
    if (result.isNotEmpty) return result.first['id'] as String;
    return null;
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE recipes (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        instructions TEXT,
        source_url TEXT,
        servings INTEGER NOT NULL DEFAULT 1,
        prep_time_minutes INTEGER,
        cook_time_minutes INTEGER,
        total_time_minutes INTEGER,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ingredients (
        id TEXT PRIMARY KEY,
        recipe_id TEXT NOT NULL,
        name TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL,
        FOREIGN KEY (recipe_id) REFERENCES recipes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE meal_plans (
        id TEXT PRIMARY KEY,
        recipe_id TEXT NOT NULL,
        date TEXT NOT NULL,
        meal_type INTEGER NOT NULL,
        servings INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (recipe_id) REFERENCES recipes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE grocery_items (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL,
        checked INTEGER NOT NULL DEFAULT 0,
        pantry_ingredient_id TEXT
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_ingredients_recipe ON ingredients (recipe_id)',
    );
    await db.execute('CREATE INDEX idx_meal_plans_date ON meal_plans (date)');

    await db.execute('''
      CREATE TABLE templates (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE template_meals (
        id TEXT PRIMARY KEY,
        template_id TEXT NOT NULL,
        day_of_week INTEGER NOT NULL,
        recipe_id TEXT NOT NULL,
        meal_type INTEGER NOT NULL,
        servings INTEGER NOT NULL,
        FOREIGN KEY (template_id) REFERENCES templates (id) ON DELETE CASCADE
      )
    ''');

    // Pantry tables (v6)
    await _addPantryTables(db);
    await _seedPantryIfEmpty(db);
  }

  // ── Recipes ──

  Future<Recipe> insertRecipe(
    Recipe recipe,
    List<RecipeIngredient> ingredients,
  ) async {
    final db = await database;
    await db.insert('recipes', recipe.toMap());
    for (final ingredient in ingredients) {
      await db.insert('recipe_ingredients', ingredient.toMap());
    }
    return recipe;
  }

  Future<List<Recipe>> getAllRecipes() async {
    final db = await database;
    final maps = await db.query('recipes', orderBy: 'created_at DESC');
    return maps.map((m) => Recipe.fromMap(m)).toList();
  }

  Future<Recipe?> getRecipe(String id) async {
    final db = await database;
    final maps = await db.query('recipes', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Recipe.fromMap(maps.first);
  }

  Future<List<RecipeIngredient>> getIngredientsForRecipe(
    String recipeId,
  ) async {
    final db = await database;
    final maps = await db.rawQuery(
      '''
      SELECT ri.*, pi.name as pantry_name
      FROM recipe_ingredients ri
      INNER JOIN pantry_ingredients pi ON ri.pantry_ingredient_id = pi.id
      WHERE ri.recipe_id = ?
      ''',
      [recipeId],
    );
    return maps.map((m) => RecipeIngredient.fromMap(m)).toList();
  }

  Future<void> updateRecipe(
    Recipe recipe,
    List<RecipeIngredient> ingredients,
  ) async {
    final db = await database;
    await db.update(
      'recipes',
      recipe.toMap(),
      where: 'id = ?',
      whereArgs: [recipe.id],
    );
    await db.delete(
      'recipe_ingredients',
      where: 'recipe_id = ?',
      whereArgs: [recipe.id],
    );
    for (final ingredient in ingredients) {
      await db.insert('recipe_ingredients', ingredient.toMap());
    }
  }

  Future<void> deleteRecipe(String id) async {
    final db = await database;
    await db.delete(
      'recipe_ingredients',
      where: 'recipe_id = ?',
      whereArgs: [id],
    );
    await db.delete('meal_plans', where: 'recipe_id = ?', whereArgs: [id]);
    await db.delete('recipes', where: 'id = ?', whereArgs: [id]);
  }

  // ── Meal Plans ──

  Future<MealPlan> insertMealPlan(MealPlan plan) async {
    final db = await database;
    await db.insert('meal_plans', plan.toMap());
    return plan;
  }

  Future<List<MealPlan>> getMealPlansForWeek(DateTime startOfWeek) async {
    final db = await database;
    final endOfWeek = startOfWeek.add(const Duration(days: 7));
    final maps = await db.query(
      'meal_plans',
      where: 'date >= ? AND date < ?',
      whereArgs: [
        startOfWeek.toIso8601String().split('T')[0],
        endOfWeek.toIso8601String().split('T')[0],
      ],
      orderBy: 'date, meal_type',
    );
    return maps.map((m) => MealPlan.fromMap(m)).toList();
  }

  Future<void> updateMealPlan(MealPlan plan) async {
    final db = await database;
    await db.update(
      'meal_plans',
      plan.toMap(),
      where: 'id = ?',
      whereArgs: [plan.id],
    );
  }

  Future<void> deleteMealPlan(String id) async {
    final db = await database;
    await db.delete('meal_plans', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearMealPlanForWeek(DateTime startOfWeek) async {
    final db = await database;
    final endOfWeek = startOfWeek.add(const Duration(days: 7));
    await db.delete(
      'meal_plans',
      where: 'date >= ? AND date < ?',
      whereArgs: [
        startOfWeek.toIso8601String().split('T')[0],
        endOfWeek.toIso8601String().split('T')[0],
      ],
    );
  }

  // ── Grocery List ──

  Future<List<GroceryItem>> getGroceryItems() async {
    final db = await database;
    final maps = await db.query('grocery_items', orderBy: 'name');
    return maps.map((m) => GroceryItem.fromMap(m)).toList();
  }

  Future<void> generateGroceryList(
    DateTime startOfWeek, {
    GroceryCalculationMethod calculationMethod =
        GroceryCalculationMethod.proportional,
  }) async {
    final db = await database;
    final endOfWeek = startOfWeek.add(const Duration(days: 7));

    // Clear existing grocery list
    await db.delete('grocery_items');

    // Get all ingredient+recipe pairs from planned meals this week
    final result = await db.rawQuery(
      '''
      SELECT pi.name, pi.id as pantry_ingredient_id, ri.unit, ri.quantity, ri.recipe_id,
             mp.id as meal_plan_id, mp.servings as meal_plan_servings, r.servings as recipe_servings
      FROM recipe_ingredients ri
      INNER JOIN pantry_ingredients pi ON ri.pantry_ingredient_id = pi.id
      INNER JOIN meal_plans mp ON ri.recipe_id = mp.recipe_id
      INNER JOIN recipes r ON ri.recipe_id = r.id
      WHERE mp.date >= ? AND mp.date < ?
    ''',
      [
        startOfWeek.toIso8601String().split('T')[0],
        endOfWeek.toIso8601String().split('T')[0],
      ],
    );

    // Two-pass aggregation for perRecipe: first sum servings per recipe,
    // then apply ceiling. Proportional can be done in one pass.
    if (calculationMethod == GroceryCalculationMethod.perRecipe) {
      // Pass 1: aggregate total servings per recipe (deduplicate by meal_plan_id)
      final Map<String, int> recipeTotalServings = {};
      final Map<String, int> recipeServingsMap = {};
      final Set<String> seenMealPlanIds = {};
      for (final row in result) {
        final recipeId = row['recipe_id'] as String? ?? '';
        final mealPlanId = row['meal_plan_id'] as String? ?? '';
        final mealPlanServings = row['meal_plan_servings'] as int;
        final recipeServings = row['recipe_servings'] as int;
        recipeServingsMap[recipeId] = recipeServings;
        // Only count each meal plan entry once (not once per ingredient)
        if (!seenMealPlanIds.contains(mealPlanId)) {
          seenMealPlanIds.add(mealPlanId);
          recipeTotalServings[recipeId] =
              (recipeTotalServings[recipeId] ?? 0) + mealPlanServings;
        }
      }

      // Pass 2: calculate batches per recipe, then scale ingredients
      final Map<String, Map<String, dynamic>> aggregated = {};
      for (final row in result) {
        final recipeId = row['recipe_id'] as String? ?? '';
        final pantryId = row['pantry_ingredient_id'] as String;
        final unit = row['unit'] as String;
        final quantity = row['quantity'] as double;
        final totalServings = recipeTotalServings[recipeId]!;
        final recipeServings = recipeServingsMap[recipeId]!;

        final batches = recipeServings > 0
            ? ((totalServings + recipeServings - 1) ~/ recipeServings)
            : totalServings;

        // Only count each ingredient once per recipe (not per meal plan entry)
        final key = '$recipeId|$pantryId|$unit';
        if (aggregated.containsKey(key)) continue;

        aggregated[key] = {
          'name': row['name'],
          'pantry_ingredient_id': pantryId,
          'unit': unit,
          'total_quantity': quantity * batches,
        };
      }

      // Merge same pantry ingredient+unit across different recipes
      final Map<String, Map<String, dynamic>> merged = {};
      for (final entry in aggregated.values) {
        final key =
            '${entry['pantry_ingredient_id']}|${entry['unit']}';
        if (merged.containsKey(key)) {
          merged[key]!['total_quantity'] =
              (merged[key]!['total_quantity'] as double) +
              (entry['total_quantity'] as double);
        } else {
          merged[key] = entry;
        }
      }

      var idx = 0;
      for (final entry in merged.values) {
        final item = GroceryItem(
          id: '${DateTime.now().millisecondsSinceEpoch}_$idx',
          name: entry['name'] as String,
          quantity: entry['total_quantity'] as double,
          unit: entry['unit'] as String,
          pantryIngredientId: entry['pantry_ingredient_id'] as String?,
        );
        await db.insert('grocery_items', item.toMap());
        idx++;
      }
    } else {
      // Proportional: one-pass aggregation by pantry_ingredient_id
      final Map<String, Map<String, dynamic>> aggregated = {};
      for (final row in result) {
        final pantryId = row['pantry_ingredient_id'] as String;
        final unit = row['unit'] as String;
        final quantity = row['quantity'] as double;
        final mealPlanServings = row['meal_plan_servings'] as int;
        final recipeServings = row['recipe_servings'] as int;

        final scaleFactor = recipeServings > 0
            ? mealPlanServings / recipeServings
            : mealPlanServings.toDouble();
        final scaledQty = quantity * scaleFactor;

        final key = '$pantryId|$unit';
        if (aggregated.containsKey(key)) {
          aggregated[key]!['total_quantity'] =
              (aggregated[key]!['total_quantity'] as double) + scaledQty;
        } else {
          aggregated[key] = {
            'name': row['name'],
            'pantry_ingredient_id': pantryId,
            'unit': unit,
            'total_quantity': scaledQty,
          };
        }
      }

      var idx = 0;
      for (final entry in aggregated.values) {
        final item = GroceryItem(
          id: '${DateTime.now().millisecondsSinceEpoch}_$idx',
          name: entry['name'] as String,
          quantity: entry['total_quantity'] as double,
          unit: entry['unit'] as String,
          pantryIngredientId: entry['pantry_ingredient_id'] as String?,
        );
        await db.insert('grocery_items', item.toMap());
        idx++;
      }
    }
  }

  Future<void> toggleGroceryItem(String id, bool checked) async {
    final db = await database;
    await db.update(
      'grocery_items',
      {'checked': checked ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearGroceryList() async {
    final db = await database;
    await db.delete('grocery_items');
  }

  Future<void> addGroceryItem(GroceryItem item) async {
    final db = await database;
    // Check if an item with the same name and unit already exists
    final existing = await db.query(
      'grocery_items',
      where: 'LOWER(name) = ? AND unit = ?',
      whereArgs: [item.name.toLowerCase(), item.unit],
    );
    if (existing.isNotEmpty) {
      // Merge quantities
      final existingItem = GroceryItem.fromMap(existing.first);
      final newQty = existingItem.quantity + item.quantity;
      await db.update(
        'grocery_items',
        {'quantity': newQty},
        where: 'id = ?',
        whereArgs: [existingItem.id],
      );
    } else {
      await db.insert('grocery_items', item.toMap());
    }
  }

  // ── Pantry ──

  Future<List<PantryIngredient>> getAllPantryIngredients() async {
    final db = await database;
    final maps = await db.query(
      'pantry_ingredients',
      orderBy: 'LOWER(name) ASC',
    );
    return maps.map((m) => PantryIngredient.fromMap(m)).toList();
  }

  Future<List<PantryIngredient>> searchPantryIngredients(
    String query,
  ) async {
    final db = await database;
    final maps = await db.query(
      'pantry_ingredients',
      where: 'LOWER(name) LIKE ?',
      whereArgs: ['%${query.toLowerCase()}%'],
      orderBy: 'LOWER(name) ASC',
    );
    return maps.map((m) => PantryIngredient.fromMap(m)).toList();
  }

  Future<PantryIngredient?> findPantryIngredientByName(String name) async {
    final db = await database;
    final maps = await db.query(
      'pantry_ingredients',
      where: 'LOWER(name) = ?',
      whereArgs: [name.toLowerCase().trim()],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return PantryIngredient.fromMap(maps.first);
  }

  Future<bool> pantryIngredientExists(String name) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM pantry_ingredients WHERE LOWER(name) = ?',
        [name.toLowerCase().trim()],
      ),
    );
    return (count ?? 0) > 0;
  }

  Future<PantryIngredient> insertPantryIngredient(
    PantryIngredient ingredient,
  ) async {
    final db = await database;
    // Check for duplicate
    final exists = await pantryIngredientExists(ingredient.name);
    if (exists) {
      throw Exception('Ingredient already exists: ${ingredient.name}');
    }
    await db.insert('pantry_ingredients', ingredient.toMap());
    return ingredient;
  }

  Future<void> updatePantryIngredient(PantryIngredient ingredient) async {
    final db = await database;
    await db.update(
      'pantry_ingredients',
      ingredient.toMap(),
      where: 'id = ?',
      whereArgs: [ingredient.id],
    );
  }

  Future<void> deletePantryIngredient(String id) async {
    final db = await database;
    // Cascade delete removes recipe_ingredients references
    await db.delete(
      'recipe_ingredients',
      where: 'pantry_ingredient_id = ?',
      whereArgs: [id],
    );
    await db.delete(
      'pantry_ingredients',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> addPantryIngredientIdToGroceryItem(
    String itemId,
    String pantryIngredientId,
  ) async {
    final db = await database;
    await db.update(
      'grocery_items',
      {'pantry_ingredient_id': pantryIngredientId},
      where: 'id = ?',
      whereArgs: [itemId],
    );
  }

  Future<void> close() async {
    final db = await database;
    db.close();
  }

  // ── Templates ──

  Future<Template> saveTemplate(
    String name,
    List<Map<String, dynamic>> meals,
  ) async {
    final db = await database;
    final templateId = const Uuid().v4();
    final template = Template(
      id: templateId,
      name: name,
      createdAt: DateTime.now(),
    );
    await db.insert('templates', template.toMap());
    for (final meal in meals) {
      // Ensure template_id is set
      final mealWithTemplateId = Map<String, dynamic>.from(meal);
      mealWithTemplateId['template_id'] = templateId;
      await db.insert('template_meals', mealWithTemplateId);
    }
    return template;
  }

  Future<List<Template>> getTemplates() async {
    final db = await database;
    final maps = await db.query('templates', orderBy: 'created_at DESC');
    return maps.map((m) => Template.fromMap(m)).toList();
  }

  Future<List<TemplateMeal>> getTemplateMeals(String templateId) async {
    final db = await database;
    final maps = await db.query(
      'template_meals',
      where: 'template_id = ?',
      whereArgs: [templateId],
    );
    return maps.map((m) => TemplateMeal.fromMap(m)).toList();
  }

  Future<void> deleteTemplate(String id) async {
    final db = await database;
    await db.delete(
      'template_meals',
      where: 'template_id = ?',
      whereArgs: [id],
    );
    await db.delete('templates', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getTemplateMealCount(String templateId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM template_meals WHERE template_id = ?',
      [templateId],
    );
    return result.first['count'] as int;
  }
}
