## Context

The current app stores ingredient names as free-text per recipe in an `ingredients` table with `recipe_id`, `name`, `quantity`, `unit`. This means the same ingredient (e.g., "chicken breast") can be entered with different capitalization, pluralization, or spelling across recipes. The grocery list aggregation does case-insensitive grouping, but still cannot consolidate "chicken breast" vs "boneless chicken breast".

A pantry catalog solves this by being the single source of truth for ingredient names. Recipes reference pantry ingredients by ID, ensuring consistency across the app.

**Current state:**
- DB version 5 with 6 tables (recipes, ingredients, meal_plans, grocery_items, templates, template_meals)
- `Ingredient` model: id, recipeId, name, quantity, unit — bound to a recipe
- Recipe edit uses free-text `TextEditingController` for ingredient names
- No categories or tags on ingredients
- ~5 screens: Recipes, Planner, Grocery, Settings (4-tab nav)

## Goals / Non-Goals

**Goals:**
- Centralized ingredient catalog (pantry) with deduplication
- Ingredient categories/tags (aisle + cuisine type)
- Pre-populated common ingredients on first launch
- Recipe ingredients must come from the pantry
- Searchable pantry UI as 5th nav tab
- Add-to-pantry with duplicate detection
- Seamless migration from existing free-text ingredients to pantry references
- Grocery aggregation benefits from normalized names

**Non-Goals:**
- User-customizable category definitions (system-defined, not user-extensible)
- Barcode scanning or external ingredient database integration
- Nutritional information tracking
- Multi-user/shared pantry
- Ingredient substitution suggestions
- Meal plan affects pantry stock (no inventory management)

## Decisions

### Decision 1: New `pantry_ingredients` table + `recipe_ingredients` join table vs. modifying `ingredients` table
**Choice**: Replace `ingredients` with `pantry_ingredients` (catalog) + `recipe_ingredients` (join).
**Rationale**: The current `ingredients` table is tightly coupled to recipes with `recipe_id` FK and `ON DELETE CASCADE`. Adding a catalog means separating the concerns: `pantry_ingredients` holds the canonical name + tags, while `recipe_ingredients` is a lightweight join table (recipe_id, pantry_ingredient_id, quantity, unit). This avoids nullable columns and mixed concerns in a single table.
**Alternatives considered:**
- *Add a `pantry_ingredient_id` column to the existing `ingredients` table*: Leads to a transitional state where both free-text name and foreign key exist, increasing complexity and migration risk.
- *Single `ingredients` table with `is_catalog` flag*: Mixes catalog entries with recipe-specific entries, harder to enforce referential integrity.

### Decision 2: Seed data via Dart migration, not a separate JSON/CSV file
**Choice**: Define seed ingredients as a Dart constant in `lib/constants/pantry_seed.dart`.
**Rationale**: The app has no asset-bundled JSON loading infrastructure. A Dart constant is type-safe, compiles into the app bundle, and can be easily maintained. Each seed entry is a `PantryIngredient` object with name and category tags.
**Trade-off**: Changing seed data requires a code release (not data-only update). Acceptable for a mobile app with infrequent ingredient catalog changes.

### Decision 3: Categories as string list, not a separate table
**Choice**: Store ingredient categories as a comma-separated string or JSON array in the `pantry_ingredients` row.
**Rationale**: Categories are small, bounded, and read-heavy. A separate `ingredient_categories` join table adds complexity without benefit for this use case. SQFlite supports storing simple lists as JSON strings. Query filtering by category is done via `LIKE '%produce%'`, which is acceptable for the expected volume (< 500 ingredients).
**Trade-off**: Not normalized; category rename requires full table scan. Acceptable because categories are system-defined and unlikely to change frequently.

### Decision 4: Autocomplete recipe ingredient picker, not a separate selection dialog
**Choice**: Replace the free-text `TextFormField` with an `Autocomplete` widget that queries `PantryProvider` as the user types.
**Rationale**: Feels native and efficient. The autocomplete pattern is familiar (search, select, done). Adding a "Add to Pantry" chip at the bottom of the dropdown handles the "not found" case inline without disrupting the editing flow.
**Alternative considered**: *Full-screen ingredients browser modal* — too disruptive for a field that was previously a simple text input.

### Decision 5: Migration strategy — version 6 with data migration
**Choice**: DB version 6, with a migration that:
1. Creates `pantry_ingredients` table
2. Creates `recipe_ingredients` table
3. Seeds pantry with common ingredients
4. Maps existing free-text ingredient names to best-match pantry entries (case-insensitive, first match)
5. Drops old `ingredients` table

**Rationale**: Existing users have recipes with free-text ingredients. Silently dropping data is unacceptable. The migration uses fuzzy matching to link existing ingredients to pantry equivalents. Unmatched ingredients are inserted into the catalog automatically.
**Risk**: Some ingredients may map incorrectly. Mitigation: log unmapped items and show a one-time "verify your pantry" prompt after migration.

## Risks / Trade-offs

- **[Risk] Migration data loss**: Existing free-text ingredients that don't match any seed pantry entry will be inserted as new pantry ingredients. This is safe but may create near-duplicates if the matching is too loose. → **Mitigation**: Use exact lowercase match first, then fall back to inserting as a new catalog entry.
- **[Risk] Recipe edit UX change**: Switching from free-text to autocomplete may feel restrictive for users who type quickly. → **Mitigation**: Autocomplete fires after 1 character; "Add to Pantry" quick-action from the dropdown handles the add flow without leaving the recipe editor.
- **[Trade-off] Seed data maintenance**: The seed ingredient list needs occasional updates. Not a significant burden for a personal meal planning app.
- **[Trade-off] Single-device focus**: The pantry is local-only. No sync or cloud backup considered.

## Migration Plan

1. **Database migration (v5 → v6)**:
   - Create `pantry_ingredients` table: `id TEXT PK, name TEXT NOT NULL UNIQUE, categories TEXT, created_at INTEGER`
   - Create `recipe_ingredients` table: `id TEXT PK, recipe_id TEXT NOT NULL FK, pantry_ingredient_id TEXT NOT NULL FK, quantity REAL, unit TEXT`
   - Insert seed pantry ingredients
   - For each existing `ingredients` row: look up matching pantry ingredient by lowercase name; if found, insert into `recipe_ingredients` with that ID; if not found, insert the name into `pantry_ingredients` first, then link
   - Drop old `ingredients` table
   - Remove index `idx_ingredients_recipe`
2. **Model changes**: Create `PantryIngredient` and `RecipeIngredient` models; remove old `Ingredient` model
3. **Provider changes**: Add `PantryProvider`; update `RecipeProvider` to use `RecipeIngredient`
4. **Screen changes**: Add `PantryScreen`; update `RecipeEditScreen` ingredient handling
5. **Grocery update**: Modify grocery generation query to join through `recipe_ingredients` → `pantry_ingredients`
6. **Rollback**: Keep old `Ingredient` model for one version; migration is one-way but preserves all data in new tables
