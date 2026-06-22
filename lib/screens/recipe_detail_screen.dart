import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';
import '../providers/recipe_provider.dart';
import 'recipe_edit_screen.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Recipe recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  Recipe? _recipe;
  List<RecipeIngredient> _ingredients = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _recipe = widget.recipe;
    _loadIngredients();
  }

  Future<void> _loadIngredients() async {
    final provider = context.read<RecipeProvider>();
    final ingredients = await provider.getIngredients(widget.recipe.id);
    setState(() {
      _ingredients = ingredients;
      _isLoading = false;
    });
  }

  String _formatTime(int? minutes) {
    if (minutes == null) return '-';
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
  }

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe ?? widget.recipe;

    return Scaffold(
      appBar: AppBar(
        title: Text(recipe.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit recipe',
            onPressed: () => _openEditScreen(context),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info cards row
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _InfoItem(
                              icon: Icons.people,
                              label: 'Servings',
                              value: '${recipe.servings}',
                            ),
                            _InfoItem(
                              icon: Icons.timer_outlined,
                              label: 'Prep',
                              value: _formatTime(recipe.prepTimeMinutes),
                            ),
                            _InfoItem(
                              icon: Icons.local_fire_department,
                              label: 'Cook',
                              value: _formatTime(recipe.cookTimeMinutes),
                            ),
                            _InfoItem(
                              icon: Icons.schedule,
                              label: 'Total',
                              value: _formatTime(recipe.totalTimeMinutes),
                            ),
                          ],
                        ),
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
                          final tiles = _ingredients.map((ing) {
                            final qty = ing.quantity % 1 == 0
                                ? ing.quantity.toInt()
                                : ing.quantity;
                            return Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: isWide ? 10 : 12,
                              ),
                              child: Text('$qty ${ing.unit} ${ing.resolvedName}'),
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

                    // Source URL
                    if (recipe.sourceUrl != null &&
                        recipe.sourceUrl!.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      OutlinedButton.icon(
                        onPressed: () => launchUrl(
                          Uri.parse(recipe.sourceUrl!),
                          mode: LaunchMode.externalApplication,
                        ),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('View Original Source'),
                      ),
                    ],

                    const SizedBox(height: 32),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildInstructions(BuildContext context, String instructions) {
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

  Widget _buildStepContent(BuildContext context, String step) {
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

  void _openEditScreen(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeEditScreen(recipe: widget.recipe),
      ),
    ).then((_) {
      // Refresh ingredients
      _loadIngredients();
      // Get updated recipe from provider and update local state
      if (mounted) {
        final provider = context.read<RecipeProvider>();
        final updatedRecipe = provider.getRecipeById(widget.recipe.id);
        if (updatedRecipe != null) {
          setState(() {
            _recipe = updatedRecipe;
          });
        }
      }
    });
  }
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Colors.grey),
        ),
      ],
    );
  }
}
