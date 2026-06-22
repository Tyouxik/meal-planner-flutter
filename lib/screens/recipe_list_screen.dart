import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/recipe_provider.dart';
import '../models/recipe.dart';
import 'recipe_edit_screen.dart';
import 'recipe_detail_screen.dart';
import 'discover_recipes_screen.dart';
import 'cook_screen.dart';

class RecipeListScreen extends StatefulWidget {
  const RecipeListScreen({super.key});

  @override
  State<RecipeListScreen> createState() => _RecipeListScreenState();
}

class _RecipeListScreenState extends State<RecipeListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RecipeProvider>().loadRecipes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.restaurant),
            tooltip: 'Cook',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CookScreen()),
              );
            },
          ),
        ],
      ),
      body: Consumer<RecipeProvider>(
        builder: (context, provider, _) {
          if (provider.recipes.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.restaurant_menu, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No recipes yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text('Tap + to add your first recipe'),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: provider.recipes.length,
            itemBuilder: (context, index) {
              final recipe = provider.recipes[index];

              // Build subtitle with servings and time info
              final subtitleParts = <String>['${recipe.servings} servings'];
              if (recipe.totalTimeMinutes != null) {
                subtitleParts.add('${recipe.totalTimeMinutes} min total');
              } else if (recipe.prepTimeMinutes != null ||
                  recipe.cookTimeMinutes != null) {
                final parts = <String>[];
                if (recipe.prepTimeMinutes != null) {
                  parts.add('prep ${recipe.prepTimeMinutes}m');
                }
                if (recipe.cookTimeMinutes != null) {
                  parts.add('cook ${recipe.cookTimeMinutes}m');
                }
                subtitleParts.add(parts.join(', '));
              }

              return ListTile(
                leading: CircleAvatar(
                  child: recipe.sourceUrl != null
                      ? const Icon(Icons.link)
                      : const Icon(Icons.restaurant),
                ),
                title: Text(recipe.name),
                subtitle: Text(subtitleParts.join('  •  ')),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (recipe.sourceUrl != null)
                      IconButton(
                        icon: const Icon(Icons.open_in_new),
                        tooltip: 'Open source',
                        onPressed: () => launchUrl(
                          Uri.parse(recipe.sourceUrl!),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _confirmDelete(context, recipe),
                    ),
                  ],
                ),
                onTap: () => _openDetailScreen(context, recipe),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddOptions(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Add Recipe'),
              subtitle: const Text('Create a new recipe manually'),
              onTap: () {
                Navigator.pop(ctx);
                _openEditScreen(context, null);
              },
            ),
            ListTile(
              leading: const Icon(Icons.explore),
              title: const Text('Discover Recipes'),
              subtitle: const Text('Search or get random recipes'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DiscoverRecipesScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openEditScreen(BuildContext context, Recipe? recipe) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeEditScreen(recipe: recipe)),
    );
  }

  void _openDetailScreen(BuildContext context, Recipe recipe) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
    );
  }

  void _confirmDelete(BuildContext context, Recipe recipe) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete recipe?'),
        content: Text(
          'Delete "${recipe.name}" and remove it from all meal plans?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<RecipeProvider>().deleteRecipe(recipe.id);
              Navigator.pop(ctx);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
