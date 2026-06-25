## MODIFIED Requirements

### Requirement: Save recipe ingredients as pantry references
**Previously**: Ingredients were saved as free-text name with quantity and unit, stored in the `ingredients` table with a `recipe_id` foreign key.
**Now**: Ingredients MUST be saved as `RecipeIngredient` objects referencing a `pantry_ingredient_id`. The system SHALL use the new `recipe_ingredients` join table.

#### Scenario: Saving a recipe with pantry ingredients
- **WHEN** a user saves a recipe with ingredients selected from the pantry
- **THEN** the system stores each ingredient as a `RecipeIngredient` with pantry_ingredient_id, quantity, and unit
- **AND** no free-text name is stored on the recipe ingredient

### Requirement: Recipe ingredient loading references pantry
**Previously**: `getIngredientsForRecipe` returned `Ingredient` objects with free-text names from the `ingredients` table.
**Now**: `getIngredientsForRecipe` SHALL return `RecipeIngredient` objects with a `pantryIngredientId`. The display name SHALL be resolved by joining with `pantry_ingredients` table at query time.

#### Scenario: Loading ingredients for a recipe
- **WHEN** the recipe edit screen loads existing ingredients
- **THEN** each ingredient shows the name from the pantry catalog
- **AND** the autocomplete pre-fills with the existing pantry ingredient
