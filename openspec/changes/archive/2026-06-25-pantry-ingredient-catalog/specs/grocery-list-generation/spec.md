## MODIFIED Requirements

### Requirement: Grocery aggregation uses pantry-normalized names
**Previously**: Grocery aggregation grouped ingredients by `name` (lowercase) + `unit` across recipes.
**Now**: The grocery aggregation SHALL group by `pantry_ingredient_id` + unit. This eliminates name-variant duplicates (e.g., "chicken breast" and "Chicken Breast" now aggregate as one line item). The display name SHALL use the canonical name from the pantry catalog.

#### Scenario: Generating grocery list with normalized names
- **WHEN** the system generates a grocery list for a week containing "Chicken Breast" and "chicken breast" in different recipes
- **THEN** the list shows a single line item "Chicken Breast" with combined quantities
- **AND** the unit is the same across both entries

### Requirement: Grocery item references pantry ingredient
The `grocery_items` table SHALL be updated to include an optional `pantry_ingredient_id` foreign key for traceability.

#### Scenario: Viewing grocery item source
- **WHEN** a user views a grocery list item
- **THEN** if the item has a pantry_ingredient_id, the system shows which pantry ingredient it corresponds to
