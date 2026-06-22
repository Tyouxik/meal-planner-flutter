date: 2026-04-03
topic: "Meal Plan Reuse — Templates & Copy from Previous Week"
status: validated

## Problem Statement

Users want to reuse meal plans across weeks — either by copying a previous week's plan or by saving a recurring meal rotation as a reusable template. Currently there's no way to do this without manually re-adding each meal.

## Constraints

- Servings are **preserved** from the source (template or previous week)
- Existing meals in the target week are **overwritten** (with confirmation)
- No new dependencies
- Consistent with existing SQLite schema style and Provider pattern
- Templates map meals by **day-of-week** (Monday=0 through Sunday=6), not absolute dates

## Approach

Three actions behind a popup menu button (more icon) in the meal planner app bar:
1. **Copy from previous week** — one-tap copy from immediately preceding week
2. **Save as template** — save current week's meals as a named template
3. **Apply template** — pick from saved templates and apply to current week

## Architecture

### Database
- New table `templates`: `id TEXT PK, name TEXT NOT NULL, created_at INTEGER NOT NULL`
- New table `template_meals`: `id TEXT PK, template_id TEXT FK, day_of_week INTEGER NOT NULL, recipe_id TEXT NOT NULL, meal_type INTEGER NOT NULL, servings INTEGER NOT NULL`
- DB version bump from 4 to 5

### Components

**MealPlannerScreen**
- Adds popup menu button to app bar actions
- Three handlers: `_copyFromPreviousWeek`, `_saveAsTemplate`, `_applyTemplate`

**MealPlanProvider**
- New methods: `copyFromPreviousWeek`, `clearWeek` (already exists)

**DatabaseHelper**
- `_onUpgrade` for v4→v5
- New methods: `saveTemplate`, `getTemplates`, `applyTemplate`, `getMealPlansForWeek` (exists), `deleteTemplate`

**Template model**
- `Template` data class with `toMap`/`fromMap`
- `TemplateMeal` data class

### Data Flow

**Copy from previous week:**
1. User taps "Copy from previous week"
2. Confirmation dialog: "This will replace all meals in the current week."
3. Provider loads previous week's meals from DB
4. For each meal, insert new meal plan entry with same recipe, meal_type, servings, but date shifted to current week's matching day-of-week
5. Reload current week's meal plans

**Save as template:**
1. User taps "Save as template"
2. Dialog asks for template name
3. Provider saves template + template_meals to DB
4. Snackbar confirmation

**Apply template:**
1. User taps "Apply template"
2. Bottom sheet lists templates with name + meal count
3. User taps a template → confirmation dialog
4. Provider clears current week, then inserts meals shifted by day-of-week
5. Reload current week's meal plans

### Error Handling

- Copy from previous week disabled if previous week has no meals
- Apply template disabled if no templates exist
- Confirmation dialogs for destructive actions (overwrite)
- Handle deleted recipes gracefully (show "Unknown" if recipe no longer exists)

### Testing Strategy

- Manual testing: copy, save, apply flows
- Verify servings preserved after copy and apply
- Verify day-of-week mapping is correct
- Verify overwrite behavior (existing meals replaced)

### Open Questions

- (none)
