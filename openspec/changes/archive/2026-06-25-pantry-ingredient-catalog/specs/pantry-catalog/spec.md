## ADDED Requirements

### Requirement: Centralized ingredient catalog
The system SHALL maintain a `pantry_ingredients` table that serves as the single source of truth for all ingredient names. Each ingredient MUST have a unique, case-insensitive name. Ingredients SHALL NOT be duplicated in the catalog.

#### Scenario: Adding a new ingredient
- **WHEN** a user adds "Chicken Breast" to the pantry
- **THEN** the system stores it as "Chicken Breast" with a unique ID and normalized name
- **AND** subsequent queries for "chicken breast" (lowercase) match this ingredient

#### Scenario: Adding a duplicate ingredient
- **WHEN** a user attempts to add "chicken breast" but "Chicken Breast" already exists
- **THEN** the system SHALL reject the duplicate
- **AND** display a message "Ingredient already exists"

### Requirement: Ingredient categories and tags
Each pantry ingredient SHALL support multiple category tags. Categories SHALL include aisle location (produce, dairy, meat, seafood, frozen, baking, spices, grains, canned, condiments, oils, beverages) and cuisine type (italian, mexican, asian, indian, american, french, mediterranean, middle-eastern, other).

#### Scenario: Viewing ingredient categories
- **WHEN** a user views an ingredient in the pantry
- **THEN** the system displays its assigned category tags (aisle + cuisine)

#### Scenario: Filtering by category
- **WHEN** a user filters the pantry by "produce" aisle
- **THEN** the system shows only ingredients tagged with "produce"

### Requirement: Pre-populated ingredients
The system SHALL seed the pantry with a curated list of common ingredients at first launch or database creation. The seed set SHALL include at least 100 ingredients covering all major categories.

#### Scenario: First launch
- **WHEN** the app starts for the first time and creates the database
- **THEN** the pantry_ingredients table is pre-populated with seed data

#### Scenario: Subsequent launches
- **WHEN** the app starts after the database has been initialized
- **THEN** the system does NOT re-insert seed ingredients

### Requirement: Pantry ingredient search
The system SHALL support searching pantry ingredients by name (case-insensitive partial match). Results SHALL be ordered alphabetically.

#### Scenario: Searching ingredients
- **WHEN** a user types "chick" in the pantry search bar
- **THEN** the system shows matching results like "Chicken Breast", "Chickpeas", "Chicken Thighs"

### Requirement: Pantry ingredient CRUD
The system SHALL allow users to create, read, update, and delete pantry ingredients. Deleting an ingredient SHALL cascade to remove it from all recipes that reference it.

#### Scenario: Editing an ingredient name
- **WHEN** a user edits a pantry ingredient's name
- **THEN** the system updates the name
- **AND** all recipes referencing this ingredient automatically use the updated name

#### Scenario: Deleting an ingredient
- **WHEN** a user deletes a pantry ingredient
- **THEN** the system removes it from the catalog
- **AND** removes all recipe_ingredients rows that reference it
