import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/pantry_provider.dart';
import '../models/pantry_ingredient.dart';
import '../constants/pantry_categories.dart';

class PantryScreen extends StatefulWidget {
  const PantryScreen({super.key});

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PantryProvider>().loadIngredients();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showAddDialog() async {
    final pantryProvider = context.read<PantryProvider>();
    final nameController = TextEditingController();
    String selectedAisle = PantryIngredientCategory.defaultAisle();
    final selectedCuisines = <String>{};

    await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Ingredient'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Ingredient Name',
                    border: OutlineInputBorder(),
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedAisle,
                  decoration: const InputDecoration(
                    labelText: 'Aisle',
                    border: OutlineInputBorder(),
                  ),
                  items: PantryIngredientCategory.aisles
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() => selectedAisle = v);
                    }
                  },
                ),
                const SizedBox(height: 16),
                const Text('Cuisine Tags', style: TextStyle(fontSize: 14)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: PantryIngredientCategory.cuisines
                      .map((c) => FilterChip(
                            label: Text(c),
                            selected: selectedCuisines.contains(c),
                            onSelected: (selected) {
                              setDialogState(() {
                                if (selected) {
                                  selectedCuisines.add(c);
                                } else {
                                  selectedCuisines.remove(c);
                                }
                              });
                            },
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                final exists = await pantryProvider.exists(name);
                if (exists) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ingredient already exists')),
                  );
                  return;
                }
                final categories = <String>[selectedAisle, ...selectedCuisines];
                final ingredient = PantryIngredient(
                  id: const Uuid().v4(),
                  name: name,
                  categories: categories,
                  createdAt: DateTime.now(),
                );
                await pantryProvider.addIngredient(ingredient);
                if (!context.mounted) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditScreen(PantryIngredient ingredient) async {
    final pantryProvider = context.read<PantryProvider>();

    final nameController = TextEditingController(text: ingredient.name);
    String selectedAisle = ingredient.categories.isNotEmpty
        ? ingredient.categories[0]
        : PantryIngredientCategory.defaultAisle();
    // Fix aisle if it's a cuisine type
    if (!PantryIngredientCategory.aisles.contains(selectedAisle)) {
      selectedAisle = PantryIngredientCategory.defaultAisle();
    }
    final selectedCuisines = <String>{
      ...ingredient.categories.where(
        (c) => PantryIngredientCategory.cuisines.contains(c),
      ),
    };

    await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Ingredient'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Ingredient Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedAisle,
                  decoration: const InputDecoration(
                    labelText: 'Aisle',
                    border: OutlineInputBorder(),
                  ),
                  items: PantryIngredientCategory.aisles
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() => selectedAisle = v);
                    }
                  },
                ),
                const SizedBox(height: 16),
                const Text('Cuisine Tags', style: TextStyle(fontSize: 14)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: PantryIngredientCategory.cuisines
                      .map((c) => FilterChip(
                            label: Text(c),
                            selected: selectedCuisines.contains(c),
                            onSelected: (selected) {
                              setDialogState(() {
                                if (selected) {
                                  selectedCuisines.add(c);
                                } else {
                                  selectedCuisines.remove(c);
                                }
                              });
                            },
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                final categories = <String>[selectedAisle, ...selectedCuisines];
                final updated = ingredient.copyWith(
                  name: name,
                  categories: categories,
                );
                await pantryProvider.updateIngredient(updated);
                if (!context.mounted) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(PantryIngredient ingredient) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Ingredient'),
        content: Text(
          'Delete "${ingredient.name}"? This will remove it from all recipes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await context.read<PantryProvider>().deleteIngredient(ingredient.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pantry'),
      ),
      body: Consumer<PantryProvider>(
        builder: (context, provider, _) {
          final ingredients = _searchQuery.isEmpty
              ? provider.ingredients
              : provider.ingredients
                  .where((i) => i.name
                      .toLowerCase()
                      .contains(_searchQuery.toLowerCase()))
                  .toList();

          if (provider.ingredients.isNotEmpty && ingredients.isEmpty) {
            return Column(
              children: [
                _buildSearchBar(),
                const Expanded(
                  child: Center(
                    child: Text(
                      'No ingredients match your search',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
              ],
            );
          }

          return Column(
            children: [
              _buildSearchBar(),
              Expanded(
                child: ingredients.isEmpty
                    ? const Center(
                        child: Text(
                          'Pantry is empty',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: ingredients.length,
                        itemBuilder: (context, index) {
                          final ingredient = ingredients[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            child: Material(
                              type: MaterialType.transparency,
                              child: ListTile(
                              title: Text(ingredient.name),
                              subtitle: ingredient.categories.isNotEmpty
                                  ? Wrap(
                                      spacing: 4,
                                      runSpacing: 2,
                                      children: ingredient.categories
                                          .map(
                                            (c) => Chip(
                                              label: Text(c,
                                                  style: const TextStyle(
                                                      fontSize: 11)),
                                              visualDensity:
                                                  VisualDensity.compact,
                                              materialTapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                            ),
                                          )
                                          .toList(),
                                    )
                                  : null,
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _showEditScreen(ingredient);
                                  } else if (value == 'delete') {
                                    _confirmDelete(ingredient);
                                  }
                                },
                                itemBuilder: (ctx) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit'),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete'),
                                  ),
                                ],
                              ),
                            ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search ingredients...',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
        ),
        onChanged: (value) => setState(() => _searchQuery = value),
      ),
    );
  }
}
