import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../services/meal_db_service.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';
import '../models/pantry_ingredient.dart';
import '../providers/recipe_provider.dart';
import '../providers/pantry_provider.dart';

class RecipeDetailViewScreen extends StatelessWidget {
  final MealDbRecipe recipe;

  const RecipeDetailViewScreen({super.key, required this.recipe});

  static Widget _buildInstructions(BuildContext context, String instructions) {
    final steps = instructions
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    if (steps.length == 1) {
      final single = steps[0];
      final colonIdx = single.indexOf(': ');
      if (colonIdx != -1) {
        return RichText(
          text: TextSpan(
            style: Theme.of(context).textTheme.bodyLarge,
            children: [
              TextSpan(
                text: single.substring(0, colonIdx),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              TextSpan(text: single.substring(colonIdx)),
            ],
          ),
        );
      }
      return Text(single);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < steps.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          Text(
            'Step ${i + 1}',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          _buildStepContent(context, steps[i]),
        ],
      ],
    );
  }

  static Widget _buildStepContent(BuildContext context, String step) {
    final colonIdx = step.indexOf(': ');
    if (colonIdx != -1) {
      return RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyLarge,
          children: [
            TextSpan(
              text: step.substring(0, colonIdx + 1),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: step.substring(colonIdx + 1)),
          ],
        ),
      );
    }
    return Text(step);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App bar with image
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: recipe.image != null
                  ? Image.network(
                      recipe.image!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.restaurant, size: 64),
                      ),
                    )
                  : Container(
                      color: Colors.grey[300],
                      child: const Icon(Icons.restaurant, size: 64),
                    ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Recipe title
                  Text(
                    recipe.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Category and cuisine chips
                  Wrap(
                    spacing: 8,
                    children: [
                      if (recipe.category != null)
                        Chip(
                          avatar: const Icon(Icons.category, size: 16),
                          label: Text(recipe.category!),
                          visualDensity: VisualDensity.compact,
                        ),
                      if (recipe.area != null)
                        Chip(
                          avatar: const Icon(Icons.place, size: 16),
                          label: Text(recipe.area!),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Add to collection button (top)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _addToCollection(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Add to My Recipes'),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Ingredients section
                  Text(
                    'Ingredients',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth > 600;
                        final tiles = recipe.ingredients.map((ing) {
                          final qty = ing.quantity % 1 == 0
                              ? ing.quantity.toInt()
                              : ing.quantity;
                          return Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: isWide ? 10 : 12,
                            ),
                            child: Text('$qty ${ing.unit} ${ing.name}'),
                          );
                        }).toList();

                        if (isWide) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              children: [
                                for (int i = 0; i < tiles.length; i += 2)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      top: i > 0 ? 4 : 0,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(child: tiles[i]),
                                        if (i + 1 < tiles.length)
                                          const SizedBox(width: 16),
                                        if (i + 1 < tiles.length)
                                          Expanded(child: tiles[i + 1]),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }

                        return Column(
                          children: [
                            for (int i = 0; i < tiles.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              tiles[i],
                            ],
                          ],
                        );
                      },
                    ),
                  ),

                  // Instructions section
                  if (recipe.instructions != null &&
                      recipe.instructions!.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Instructions',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: _buildInstructions(context, recipe.instructions!),
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Add to collection button (bottom)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _addToCollection(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Add to My Recipes'),
                    ),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addToCollection(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add "${recipe.name}"?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${recipe.ingredients.length} ingredients'),
            if (recipe.category != null) Text('Category: ${recipe.category}'),
            if (recipe.area != null) Text('Cuisine: ${recipe.area}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // Show loading
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // Convert to app format
      final converted = MealDbToRecipeConverter.convert(recipe);

      // Create recipe
      final recipeId = const Uuid().v4();
      final newRecipe = Recipe(
        id: recipeId,
        name: converted['name'] as String,
        servings: converted['servings'] as int,
        instructions: converted['instructions'] as String?,
        sourceUrl: converted['sourceUrl'] as String?,
        prepTimeMinutes: null,
        cookTimeMinutes: null,
        totalTimeMinutes: null,
        createdAt: DateTime.now(),
      );

      // Create ingredients - look up or insert pantry ingredients
      final pantryProvider = context.read<PantryProvider>();
      final ingredients = <RecipeIngredient>[];
      for (final ing in converted['ingredients'] as List) {
        final ingName = ing['name'] as String;
        // Find or create pantry ingredient
        var pantryIngredient =
            await pantryProvider.findByName(ingName);
        if (pantryIngredient == null) {
          final newIngredient = PantryIngredient(
            id: const Uuid().v4(),
            name: ingName,
            categories: [],
            createdAt: DateTime.now(),
          );
          pantryIngredient =
              await pantryProvider.addIngredient(newIngredient);
        }
        ingredients.add(
          RecipeIngredient(
            id: const Uuid().v4(),
            recipeId: recipeId,
            pantryIngredientId: pantryIngredient.id,
            quantity: (ing['quantity'] as num).toDouble(),
            unit: ing['unit'] as String,
            resolvedName: pantryIngredient.name,
          ),
        );
      }

      // Save to database
      if (!context.mounted) return;
      await context.read<RecipeProvider>().addRecipe(newRecipe, ingredients);

      // Hide loading and go back
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading
      Navigator.pop(context); // Go back to discover screen

      // Show success
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Added "${newRecipe.name}"')));
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to add recipe: $e')));
    }
  }
}
