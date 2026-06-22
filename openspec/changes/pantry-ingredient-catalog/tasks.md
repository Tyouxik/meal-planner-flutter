## 1. Database Migration

- [x] 1.1 Create `PantryIngredientCategory` helper with aisle and cuisine constants in `lib/constants/`
- [x] 1.2 Define `pantry_ingredients` table schema and `recipe_ingredients` join table schema
- [x] 1.3 Create seed data file (`lib/constants/pantry_seed.dart`) with ~130+ common ingredients across categories
- [x] 1.4 Implement DB migration v5→v6: create new tables, seed pantry, migrate existing ingredients
- [x] 1.5 Add indexes on `recipe_ingredients(pantry_ingredient_id)` and `recipe_ingredients(recipe_id)`

## 2. Models

- [x] 2.1 Create `PantryIngredient` model (id, name, categories list, createdAt) with `toMap`/`fromMap`
- [x] 2.2 Create `RecipeIngredient` model (id, recipeId, pantryIngredientId, quantity, unit) with `toMap`/`fromMap`
- [x] 2.3 Add `toPantryIngredient()` factory to `PantryIngredientCategory` for creating from seed data
- [ ] 2.4 Remove old `Ingredient` model (or keep for backward compat during migration)

## 3. Provider

- [x] 3.1 Create `PantryProvider` (ChangeNotifier) with: load, search, add (with duplicate check), update, delete methods
- [x] 3.2 Update `RecipeProvider.getIngredients()` to return `RecipeIngredient` objects with pantry-resolved names
- [x] 3.3 Update `RecipeProvider.addRecipe()` and `updateRecipe()` to accept `RecipeIngredient` list
- [x] 3.4 Register `PantryProvider` in `MultiProvider` in `main.dart`

## 4. Pantry Screen (New Tab)

- [x] 4.1 Create `PantryScreen` with alphabetical ingredient list and search bar
- [x] 4.2 Add FAB for adding new ingredients with dialog (name, aisle dropdown, cuisine tags)
- [x] 4.3 Implement duplicate detection in add flow
- [x] 4.4 Add ingredient detail/edit screen (tap to edit name/categories, delete with confirmation)
- [x] 4.5 Add `PantryScreen` as 5th tab in bottom navigation bar (between Grocery and Settings)

## 5. Recipe Editor — Pantry-Aware Ingredient Picker

- [x] 5.1 Replace free-text `TextFormField` for ingredient names with `Autocomplete` widget querying `PantryProvider`
- [x] 5.2 Add "Add to Pantry" quick-action button in autocomplete when ingredient not found
- [x] 5.3 Update `_IngredientEntry` to store pantry ingredient reference
- [x] 5.4 Update `_save()` to create `RecipeIngredient` objects instead of `Ingredient` objects

## 6. Grocery List — Updated Aggregation

- [x] 6.1 Update `generateGroceryList()` to join through `recipe_ingredients` → `pantry_ingredients`
- [x] 6.2 Group by `pantry_ingredient_id` instead of name for deduplication
- [x] 6.3 Add optional `pantry_ingredient_id` column to `grocery_items` table

## 7. Recipe Importer

- [x] 7.1 Update `RecipeImporter` to map imported ingredient names to pantry entries
- [x] 7.2 If an imported ingredient name doesn't exist in pantry, insert it as a new pantry entry

## 8. Cleanup & Verification

- [ ] 8.1 Remove orphaned `Ingredient` model and old `ingredients` table references (kept for backward compat)
- [x] 8.2 Run `flutter analyze` — clean (0 errors, 1 pre-existing unused_element warning)
- [x] 8.3 Run `flutter test` — 41/41 pass
- [ ] 8.4 Verify migration works: existing recipes display ingredients correctly after upgrade
