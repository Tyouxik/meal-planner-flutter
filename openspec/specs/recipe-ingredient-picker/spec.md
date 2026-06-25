## ADDED Requirements

### Requirement: Pantry-aware ingredient autocomplete in recipe editor
When editing a recipe, the ingredient name field SHALL be an autocomplete search that queries pantry ingredients. The user MUST select from existing pantry items — free-text ingredient names SHALL NOT be allowed. The autocomplete SHALL trigger after 1 character typed and show a dropdown of matching pantry items.

#### Scenario: Typing in ingredient field
- **WHEN** a user types "ch" in the ingredient name field while editing a recipe
- **THEN** the system shows a dropdown with pantry ingredients matching "ch" (e.g., "Chicken Breast", "Chickpeas", "Cheese", "Chocolate")

#### Scenario: Selecting a pantry ingredient
- **WHEN** a user selects "Chicken Breast" from the autocomplete dropdown
- **THEN** the ingredient is added to the recipe with the pantry ingredient ID

#### Scenario: Typing a non-existent ingredient
- **WHEN** a user types a name that doesn't match any pantry ingredient and leaves the field
- **THEN** the system shows an error "Ingredient not found in pantry. Add it first."
- **AND** includes a quick-action button "Add to Pantry" that opens the add-ingredient dialog

### Requirement: Recipe ingredient model references pantry
The recipe ingredient model (`RecipeIngredient`) SHALL reference a `pantryIngredientId` instead of storing a free-text `name`. The quantity and unit fields SHALL remain on the recipe ingredient. The display name SHALL be resolved from the pantry ingredient at render time.

#### Scenario: Displaying recipe ingredients
- **WHEN** a recipe detail screen loads
- **THEN** each ingredient displays its name from the pantry catalog
- **AND** shows quantity and unit as before

#### Scenario: Renaming a pantry ingredient
- **WHEN** a user renames "Chicken Breast" to "Chicken Breast (Boneless)" in the pantry
- **THEN** all recipes that reference this ingredient automatically show the updated name
