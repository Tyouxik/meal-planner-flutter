# PROJECT KNOWLEDGE BASE

**Generated:** 2026-04-02
**Project:** meal_planner (Flutter)
**Stack:** Dart 3.9, Flutter, sqflite, provider

## OVERVIEW
Meal planning Flutter app with SQLite persistence. Manages recipes, weekly meal plans, grocery lists. Material 3 UI with bottom navigation (4 tabs).

## STRUCTURE
```
lib/
├── main.dart              # Entry: MultiProvider + NavigationBar
├── db/database_helper.dart # SQLite singleton (v3 migrations)
├── models/                 # Data classes with toMap/fromMap
├── providers/              # ChangeNotifier state (Recipe, MealPlan, Grocery, Settings)
├── screens/                # 5 screens (List, Edit, Planner, Grocery, Settings)
├── services/               # RecipeImporter
├── constants/              # Units
└── widgets/                # (empty)
```

## WHERE TO LOOK
| Task | Location | Notes |
|------|----------|-------|
| Add new screen | lib/screens/ | Follow StatefulWidget + Provider pattern |
| DB schema | lib/db/database_helper.dart | Migrations in `_onUpgrade` |
| State management | lib/providers/ | ChangeNotifier per model |
| Model changes | lib/models/ | Add toMap/fromMap |

## CONVENTIONS
- Provider: `ChangeNotifier` + `MultiProvider` in main.dart
- DB: Singleton pattern (`DatabaseHelper.instance`)
- Models: `toMap()` / `factory.fromMap()` for serialization
- Screens: StatefulWidget with `addPostFrameCallback` for init

## ANTI-PATTERNS (THIS PROJECT)
- No explicit anti-patterns found
- Uses standard Flutter/Provider patterns

## UNIQUE STYLES
- Grocery generation: aggregates ingredients by name+unit, scales by household size
- Meal plan: week-based with meal_type integer (0,1,2)
- Timestamps: stored as millisecondsSinceEpoch

## COMMANDS
```bash
flutter run              # Run app
flutter analyze         # Lint check
flutter test            # Run tests
```

## NOTES
- DB version 3 with ALTER migrations (v2: source_url, v3: time fields)
- Indexes: `idx_ingredients_recipe`, `idx_meal_plans_date`
- UUID for IDs (uuid package)
