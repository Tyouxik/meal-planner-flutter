## ADDED Requirements

### Requirement: Pantry screen as 5th navigation tab
The system SHALL add a new "Pantry" screen as the 5th tab in the bottom navigation bar, positioned between "Grocery" and "Settings". The tab icon SHALL be `Icons.kitchen` and the label SHALL be "Pantry".

#### Scenario: Navigating to Pantry
- **WHEN** a user taps the "Pantry" tab in the bottom navigation
- **THEN** the system displays the pantry screen with the ingredient list

### Requirement: Pantry list view
The pantry screen SHALL display all ingredients in a scrollable list sorted alphabetically. Each item SHALL show the ingredient name and its primary category tags (e.g., aisle). The screen SHALL load ingredients from `PantryProvider` on init.

#### Scenario: Viewing pantry list
- **WHEN** the pantry screen loads
- **THEN** the system displays all ingredients in alphabetical order
- **AND** each item shows the ingredient name and its aisle category chip

### Requirement: Pantry search bar
The pantry screen SHALL have a search bar at the top. As the user types, the list SHALL filter to show matching ingredients (case-insensitive partial match on name).

#### Scenario: Searching in pantry
- **WHEN** a user types "onion" in the search bar
- **THEN** the list filters to show only ingredients containing "onion" in their name
- **AND** the filtered list updates on each keystroke

### Requirement: Add ingredient button
The pantry screen SHALL have a FAB (Floating Action Button) to add new ingredients. Tapping it SHALL open a dialog/bottom sheet with fields for: name, aisle category, and cuisine tags.

#### Scenario: Adding an ingredient via FAB
- **WHEN** a user taps the + FAB on the pantry screen
- **THEN** the system shows an add ingredient dialog with name field, aisle dropdown, and multi-select cuisine tags

### Requirement: Duplicate detection on add
When adding an ingredient, the system SHALL check for an existing ingredient with the same name (case-insensitive). If found, it SHALL show an error and not insert a duplicate.

#### Scenario: Adding existing ingredient
- **WHEN** a user tries to add "Chicken Breast" but it already exists
- **THEN** the system shows "Ingredient already exists" error
- **AND** the ingredient is not added

#### Scenario: Adding new ingredient successfully
- **WHEN** a user fills in a new unique ingredient name and category tags
- **THEN** the system adds it to the pantry
- **AND** the list refreshes to show the new ingredient

### Requirement: Pantry ingredient detail/tap action
Tapping an ingredient in the pantry list SHALL navigate to a detail/edit screen where the user can view and edit the ingredient's name, aisle category, and cuisine tags, or delete the ingredient with confirmation.

#### Scenario: Editing pantry ingredient
- **WHEN** a user taps an ingredient and edits its name
- **THEN** the system updates the ingredient
- **AND** the list refreshes

#### Scenario: Deleting pantry ingredient
- **WHEN** a user taps delete on an ingredient and confirms
- **THEN** the system removes it from the catalog
- **AND** the list refreshes
