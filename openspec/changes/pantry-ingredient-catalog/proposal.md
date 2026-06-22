## Why

Ingredient names are currently free-text per recipe — "chicken breast", "Chicken Breast", "chicken breasts", "onion", "brown onion" all coexist as separate entries. This causes ingredient fragmentation across recipes, imprecise grocery aggregation (same ingredient listed multiple times with slightly different names), and no ability to browse or search ingredients consistently. A centralized ingredient catalog (pantry) solves this by standardizing ingredient names, pre-populating common ingredients, and enforcing that recipes only reference known pantry items.

## What Changes

- **New `pantry_ingredients` table**: Centralized ingredient catalog with id, name, category/tags, and aisle metadata
- **New `RecipeIngredient` model**: Links a recipe's ingredient reference to a pantry ingredient (instead of storing free-text names)
- **New pantry screen**: A 5th bottom navigation tab to browse, search, and manage the pantry
- **New pantry provider**: `ChangeNotifier` for pantry state management
- **Pre-populated ingredients**: Seed data with ~100+ common ingredients across categories (produce, dairy, meat, pantry staples, spices, etc.)
- **Ingredient categories/tags**: Each pantry ingredient gets category tags — e.g., aisle (produce, dairy, meat, frozen, baking, spices) and cuisine type (italian, mexican, asian, etc.)
- **Add ingredient flow**: User can add new ingredients to the pantry with duplicate detection (case-insensitive name check)
- **Recipe ingredient picker**: When editing a recipe, ingredient name field becomes a searchable dropdown that queries the pantry
- **Migration**: Existing `ingredients` table's free-text `name` migrates to reference `pantry_ingredients.id` via new `recipe_ingredients` join table
- **Grocery generation**: Updated to work with the new normalized ingredient references
- **BREAKING**: `ingredients` table schema changes — the `name` + `recipe_id` fields are replaced by a `recipe_ingredients` join table referencing `pantry_ingredients`

## Capabilities

### New Capabilities
- `pantry-catalog`: Centralized ingredient catalog with search, add, duplicate detection, and category tagging
- `pantry-screen`: Bottom navigation tab for browsing and managing the pantry (list view, search bar, add button)
- `recipe-ingredient-picker`: When editing a recipe, ingredient field becomes a searchable pantry-aware autocomplete that enforces selection from the catalog

### Modified Capabilities
- `recipe-management`: Recipe ingredient editing shifts from free-text input to pantry-sourced autocomplete; the ingredient data model changes from embedded `Ingredient` objects to `RecipeIngredient` objects referencing pantry items
- `grocery-list-generation`: Aggregation logic updates to join through `recipe_ingredients` → `pantry_ingredients` instead of the old flat `ingredients` table

## Impact

- **Database**: New `pantry_ingredients` table + `recipe_ingredients` join table (replacing `ingredients`). Migration from v5 to v6 required.
- **Models**: New `PantryIngredient` model. Current `Ingredient` model replaced by `RecipeIngredient` referencing pantry id.
- **Providers**: New `PantryProvider`. `RecipeProvider` updated for new ingredient model.
- **Screens**: New `PantryScreen`. `RecipeEditScreen` ingredient inputs become pantry-aware pickers.
- **Constants**: Category/tag enums added.
- **Services**: `RecipeImporter` updated to map imported ingredients to pantry entries.
- **Dependencies**: No new external dependencies.
