import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/recipe_provider.dart';
import '../providers/grocery_provider.dart';
import '../providers/settings_provider.dart';
import '../models/recipe.dart';
import '../models/grocery_item.dart';
import '../models/grocery_calculation_method.dart';
import 'recipe_detail_screen.dart';

class CookScreen extends StatefulWidget {
  final Map<String, int>? preselectedRecipes; // recipeId -> servings
  final Set<String>?
  filterRecipeIds; // Only show these recipes (null = show all)
  final Map<String, int>?
  mealPlanServings; // recipeId -> total servings from meal plan

  const CookScreen({
    super.key,
    this.preselectedRecipes,
    this.filterRecipeIds,
    this.mealPlanServings,
  });

  @override
  State<CookScreen> createState() => _CookScreenState();
}

class _CookScreenState extends State<CookScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  // Phase: 'select' | 'ingredients' | 'cooking'
  String _phase = 'select';

  // Selected recipes with servings
  late Map<String, int> _selectedRecipes; // recipeId -> servings

  List<_AggregatedIngredient> _aggregatedIngredients = [];
  final Set<int> _selectedIngredientIndices = {};

  @override
  void initState() {
    super.initState();
    // Only pre-select if not using filter (i.e., not coming from MealPlanner)
    if (widget.filterRecipeIds == null) {
      _selectedRecipes = Map.from(widget.preselectedRecipes ?? {});
    } else {
      _selectedRecipes = {};
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RecipeProvider>().loadRecipes();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleRecipeSelection(String recipeId, int defaultServings) {
    if (_selectedRecipes.containsKey(recipeId)) {
      _selectedRecipes.remove(recipeId);
    } else {
      // Calculate servings based on calculation method
      int servings = defaultServings;
      if (widget.mealPlanServings != null &&
          widget.mealPlanServings!.containsKey(recipeId)) {
        final mealPlanServings = widget.mealPlanServings![recipeId]!;
        final recipe = context.read<RecipeProvider>().getRecipeById(recipeId);
        if (recipe != null) {
          final calcMethod = context
              .read<SettingsProvider>()
              .groceryCalculationMethod;
          if (calcMethod == GroceryCalculationMethod.perRecipe) {
            // Round up to whole recipe batches
            if (recipe.servings > 0) {
              servings =
                  ((mealPlanServings + recipe.servings - 1) ~/
                      recipe.servings) *
                  recipe.servings;
            } else {
              servings = mealPlanServings;
            }
          } else {
            // Proportional - use actual servings
            servings = mealPlanServings;
          }
        }
      }
      _selectedRecipes[recipeId] = servings;
    }
    setState(() {});
  }

  void _updateServings(String recipeId, int servings) {
    if (servings > 0) {
      _selectedRecipes[recipeId] = servings;
    } else {
      _selectedRecipes.remove(recipeId);
    }
    setState(() {});
  }

  Future<void> _goToIngredients() async {
    final recipeProvider = context.read<RecipeProvider>();
    final settingsProvider = context.read<SettingsProvider>();
    final calculationMethod = settingsProvider.groceryCalculationMethod;

    // Get all ingredients for selected recipes
    final allIngredients = <_RecipeIngredient>[];

    for (final entry in _selectedRecipes.entries) {
      final recipeId = entry.key;
      final targetServings = entry.value;
      final recipe = recipeProvider.getRecipeById(recipeId);
      if (recipe == null) continue;

      final ingredients = await recipeProvider.getIngredients(recipeId);
      final recipeServings = recipe.servings;

      for (final ing in ingredients) {
        double scaledQty;
        if (calculationMethod == GroceryCalculationMethod.perRecipe) {
          if (recipeServings > 0) {
            final batches =
                ((targetServings + recipeServings - 1) / recipeServings)
                    .floor();
            scaledQty = ing.quantity * batches;
          } else {
            scaledQty = ing.quantity * targetServings;
          }
        } else {
          if (recipeServings > 0) {
            scaledQty = ing.quantity * targetServings / recipeServings;
          } else {
            scaledQty = ing.quantity * targetServings;
          }
        }

        allIngredients.add(
          _RecipeIngredient(
            name: ing.resolvedName,
            quantity: scaledQty,
            unit: ing.unit,
            recipeName: recipe.name,
          ),
        );
      }
    }

    // Aggregate ingredients by name + unit
    final aggregatedMap = <String, _AggregatedIngredient>{};
    for (final ing in allIngredients) {
      final key = '${ing.name.toLowerCase()}|${ing.unit}';
      if (aggregatedMap.containsKey(key)) {
        aggregatedMap[key]!.quantity += ing.quantity;
      } else {
        aggregatedMap[key] = _AggregatedIngredient(
          name: ing.name,
          quantity: ing.quantity,
          unit: ing.unit,
        );
      }
    }

    // Sort by name
    final sorted = aggregatedMap.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    setState(() {
      _aggregatedIngredients = sorted;
      _phase = 'ingredients';
    });
  }

  void _goBackToSelect() {
    setState(() => _phase = 'select');
  }

  void _startCooking() {
    setState(() => _phase = 'cooking');
  }

  void _toggleIngredientSelection(int index) {
    setState(() {
      if (_selectedIngredientIndices.contains(index)) {
        _selectedIngredientIndices.remove(index);
      } else {
        _selectedIngredientIndices.add(index);
      }
    });
  }

  Future<void> _addSelectedToGroceryList() async {
    final items = _selectedIngredientIndices.map((i) {
      final ing = _aggregatedIngredients[i];
      return GroceryItem(
        id: 'cook_${DateTime.now().millisecondsSinceEpoch}_$i',
        name: ing.name,
        quantity: ing.quantity,
        unit: ing.unit,
      );
    }).toList();

    await context.read<GroceryProvider>().addItemsToGroceryList(items);
    setState(() => _selectedIngredientIndices.clear());

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${items.length} ingredient${items.length == 1 ? '' : 's'} added to grocery list')),
      );
    }
  }

  Future<void> _addAllToGroceryList() async {
    final items = _aggregatedIngredients.asMap().entries.map((entry) {
      final ing = entry.value;
      return GroceryItem(
        id: 'cook_${DateTime.now().millisecondsSinceEpoch}_${entry.key}',
        name: ing.name,
        quantity: ing.quantity,
        unit: ing.unit,
      );
    }).toList();

    await context.read<GroceryProvider>().addItemsToGroceryList(items);
    setState(() => _selectedIngredientIndices.clear());

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${items.length} ingredient${items.length == 1 ? '' : 's'} added to grocery list')),
      );
    }
  }

  void _openRecipeDetail(Recipe recipe) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        leading: _phase != 'select'
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  if (_phase == 'cooking') {
                    _goToIngredients();
                  } else {
                    _goBackToSelect();
                  }
                },
              )
            : null,
      ),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  String _getAppBarTitle() {
    switch (_phase) {
      case 'select':
        return 'Select Recipes';
      case 'ingredients':
        return 'Ingredients';
      case 'cooking':
        return 'Start Cooking';
      default:
        return 'Cook';
    }
  }

  Widget _buildBody() {
    switch (_phase) {
      case 'select':
        return _buildRecipeSelection();
      case 'ingredients':
        return _buildIngredientList();
      case 'cooking':
        return _buildCookingSelection();
      default:
        return const SizedBox();
    }
  }

  Widget? _buildBottomBar() {
    switch (_phase) {
      case 'select':
        if (_selectedRecipes.isEmpty) return null;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: _goToIngredients,
              icon: const Icon(Icons.arrow_forward),
              label: Text('Cook (${_selectedRecipes.length})'),
            ),
          ),
        );
      case 'ingredients':
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: _selectedIngredientIndices.isNotEmpty
                      ? OutlinedButton.icon(
                          onPressed: _addSelectedToGroceryList,
                          icon: const Icon(Icons.add_shopping_cart, size: 18),
                          label: Text(
                            'Add Selected (${_selectedIngredientIndices.length})',
                          ),
                        )
                      : OutlinedButton.icon(
                          onPressed: _addAllToGroceryList,
                          icon: const Icon(Icons.add_shopping_cart, size: 18),
                          label: const Text('Add All to List'),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _startCooking,
                    icon: const Icon(Icons.restaurant),
                    label: const Text('Start Cooking'),
                  ),
                ),
              ],
            ),
          ),
        );
      case 'cooking':
        return null;
      default:
        return null;
    }
  }

  Widget _buildRecipeSelection() {
    return Consumer<RecipeProvider>(
      builder: (context, provider, _) {
        // Apply filter if provided (from MealPlanner)
        List<Recipe> allRecipes;
        if (widget.filterRecipeIds != null) {
          allRecipes = provider.recipes
              .where((r) => widget.filterRecipeIds!.contains(r.id))
              .toList();
        } else {
          allRecipes = provider.recipes;
        }

        // Get selected recipes (always visible, pinned to top)
        final selectedList =
            _selectedRecipes.keys
                .map((id) => provider.getRecipeById(id))
                .whereType<Recipe>()
                .where((r) => widget.filterRecipeIds?.contains(r.id) ?? true)
                .toList()
              ..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              );

        // Get unselected recipes, filter by search query
        final unselectedList =
            allRecipes.where((r) => !_selectedRecipes.containsKey(r.id)).where((
              r,
            ) {
              if (_searchQuery.isEmpty) return true;
              return r.name.toLowerCase().contains(_searchQuery.toLowerCase());
            }).toList()..sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );

        if (selectedList.isEmpty && unselectedList.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.restaurant_menu, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  provider.recipes.isEmpty
                      ? 'No recipes yet'
                      : 'No recipes found',
                  style: const TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search recipes...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ),
            if (_selectedRecipes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '${_selectedRecipes.length} recipe${_selectedRecipes.length == 1 ? '' : 's'} selected',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            Expanded(
              child: ListView(
                children: [
                  if (selectedList.isNotEmpty) ...[
                    for (final recipe in selectedList)
                      _buildRecipeTile(recipe, true),
                    if (unselectedList.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: Container(
                          width: 50,
                          height: 3,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                  for (final recipe in unselectedList)
                    _buildRecipeTile(recipe, false),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecipeTile(Recipe recipe, bool isSelected) {
    final selectedServings = _selectedRecipes[recipe.id] ?? recipe.servings;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () => _openRecipeDetail(recipe),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Row(
            children: [
              // Checkbox for selection (separate from tap)
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: isSelected,
                  onChanged: (_) =>
                      _toggleRecipeSelection(recipe.id, recipe.servings),
                ),
              ),
              const SizedBox(width: 12),
              // Recipe info (tappable)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    isSelected
                        ? Row(
                            children: [
                              const Text('Servings: '),
                              SizedBox(
                                width: 60,
                                child: TextField(
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 8,
                                    ),
                                  ),
                                  controller: TextEditingController(
                                    text: '$selectedServings',
                                  ),
                                  onChanged: (v) {
                                    final servings = int.tryParse(v);
                                    if (servings != null) {
                                      _updateServings(recipe.id, servings);
                                    }
                                  },
                                ),
                              ),
                            ],
                          )
                        : Text('${recipe.servings} servings'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Servings badge
              CircleAvatar(
                radius: 18,
                child: Text(
                  '${recipe.servings}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIngredientList() {
    if (_aggregatedIngredients.isEmpty) {
      return const Center(
        child: Text(
          'No ingredients found',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            'Have these ingredients prepped and ready before you start cooking.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 600;

              if (isWide) {
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 5,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 2,
                  ),
                  itemCount: _aggregatedIngredients.length,
                  itemBuilder: (context, index) {
                    final ing = _aggregatedIngredients[index];
                    final qty = ing.quantity % 1 == 0
                        ? ing.quantity.toInt()
                        : ing.quantity.toStringAsFixed(1);
                    final isSelected =
                        _selectedIngredientIndices.contains(index);

                    return ListTile(
                      dense: true,
                      leading: Checkbox(
                        value: isSelected,
                        onChanged: (_) =>
                            _toggleIngredientSelection(index),
                      ),
                      title: Text('$qty ${ing.unit} ${ing.name}'),
                      onTap: () => _toggleIngredientSelection(index),
                    );
                  },
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: _aggregatedIngredients.length,
                itemBuilder: (context, index) {
                  final ing = _aggregatedIngredients[index];
                  final qty = ing.quantity % 1 == 0
                      ? ing.quantity.toInt()
                      : ing.quantity.toStringAsFixed(1);
                  final isSelected =
                      _selectedIngredientIndices.contains(index);

                  return ListTile(
                    leading: Checkbox(
                      value: isSelected,
                      onChanged: (_) =>
                          _toggleIngredientSelection(index),
                    ),
                    title: Text('$qty ${ing.unit} ${ing.name}'),
                    onTap: () => _toggleIngredientSelection(index),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCookingSelection() {
    return Consumer<RecipeProvider>(
      builder: (context, provider, _) {
        final selectedRecipes = _selectedRecipes.keys
            .map((id) => provider.getRecipeById(id))
            .whereType<Recipe>()
            .toList();

        if (selectedRecipes.isEmpty) {
          return const Center(
            child: Text(
              'No recipes selected',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: selectedRecipes.length,
          itemBuilder: (context, index) {
            final recipe = selectedRecipes[index];
            final servings = _selectedRecipes[recipe.id] ?? recipe.servings;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(child: Text('${recipe.servings}')),
                title: Text(recipe.name),
                subtitle: Text('Makes $servings servings'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openRecipeDetail(recipe),
              ),
            );
          },
        );
      },
    );
  }
}

class _RecipeIngredient {
  final String name;
  final double quantity;
  final String unit;
  final String recipeName;

  _RecipeIngredient({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.recipeName,
  });
}

class _AggregatedIngredient {
  final String name;
  double quantity;
  final String unit;

  _AggregatedIngredient({
    required this.name,
    required this.quantity,
    required this.unit,
  });
}
