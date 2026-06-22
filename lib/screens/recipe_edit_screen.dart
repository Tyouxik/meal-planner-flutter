import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/recipe.dart';
import '../models/recipe_ingredient.dart';
import '../models/pantry_ingredient.dart';
import '../providers/recipe_provider.dart';
import '../providers/pantry_provider.dart';
import '../services/recipe_importer.dart';
import '../constants/units.dart';
import '../constants/pantry_categories.dart';

class RecipeEditScreen extends StatefulWidget {
  final Recipe? recipe;

  const RecipeEditScreen({super.key, this.recipe});

  @override
  State<RecipeEditScreen> createState() => _RecipeEditScreenState();
}

class _RecipeEditScreenState extends State<RecipeEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _servingsController = TextEditingController(text: '4');
  final _sourceUrlController = TextEditingController();
  final _prepTimeController = TextEditingController();
  final _cookTimeController = TextEditingController();
  final _totalTimeController = TextEditingController();
  final List<_IngredientEntry> _ingredients = [];
  bool _isLoading = true;
  bool _isImporting = false;

  bool get _isEditing => widget.recipe != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _loadExistingRecipe();
    } else {
      _isLoading = false;
    }
  }

  Future<void> _loadExistingRecipe() async {
    final provider = context.read<RecipeProvider>();
    final pantryProvider = context.read<PantryProvider>();
    _nameController.text = widget.recipe!.name;
    _instructionsController.text = widget.recipe!.instructions ?? '';
    _servingsController.text = widget.recipe!.servings.toString();
    _sourceUrlController.text = widget.recipe!.sourceUrl ?? '';
    if (widget.recipe!.prepTimeMinutes != null) {
      _prepTimeController.text = widget.recipe!.prepTimeMinutes.toString();
    }
    if (widget.recipe!.cookTimeMinutes != null) {
      _cookTimeController.text = widget.recipe!.cookTimeMinutes.toString();
    }
    if (widget.recipe!.totalTimeMinutes != null) {
      _totalTimeController.text = widget.recipe!.totalTimeMinutes.toString();
    }

    if (pantryProvider.ingredients.isEmpty) {
      await pantryProvider.loadIngredients();
    }

    final ingredients = await provider.getIngredients(widget.recipe!.id);
    setState(() {
      _ingredients.addAll(
        ingredients.map(
          (i) {
            final pantryIng = pantryProvider.ingredients.cast<PantryIngredient?>().firstWhere(
              (p) => p?.id == i.pantryIngredientId,
              orElse: () => null,
            );
            return _IngredientEntry(
              pantryIngredient: pantryIng,
              nameController: TextEditingController(text: i.resolvedName),
              quantityController: TextEditingController(
                text: i.quantity.toString(),
              ),
              selectedUnit: IngredientUnits.normalize(i.unit),
            );
          },
        ),
      );
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _instructionsController.dispose();
    _servingsController.dispose();
    _sourceUrlController.dispose();
    _prepTimeController.dispose();
    _cookTimeController.dispose();
    _totalTimeController.dispose();
    for (final entry in _ingredients) {
      entry.dispose();
    }
    super.dispose();
  }

  void _addIngredient() {
    setState(() {
      _ingredients.add(_IngredientEntry());
    });
  }

  void _removeIngredient(int index) {
    setState(() {
      _ingredients[index].dispose();
      _ingredients.removeAt(index);
    });
  }

  Future<void> _importFromUrl() async {
    final controller = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Recipe'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'URL (website or YouTube)',
            hintText: 'https://...',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text;
              Navigator.pop(ctx, text);
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );

    if (url == null || url.trim().isEmpty) return;

    setState(() => _isImporting = true);

    try {
      final imported = await RecipeImporter.importFromUrl(url.trim());
      final pantryProvider = context.read<PantryProvider>();

      // Ensure pantry is loaded
      if (pantryProvider.ingredients.isEmpty) {
        await pantryProvider.loadIngredients();
      }

      // Map imported ingredients to pantry entries
      final entries = <_IngredientEntry>[];
      for (final ing in imported.ingredients) {
        PantryIngredient? pantryIng =
            await pantryProvider.findByName(ing.name);

        // If not found in pantry, auto-add it with default category
        if (pantryIng == null) {
          pantryIng = await pantryProvider.addIngredient(
            PantryIngredient(
              id: const Uuid().v4(),
              name: ing.name,
              categories: [PantryIngredientCategory.defaultAisle()],
              createdAt: DateTime.now(),
            ),
          );
        }

        entries.add(
          _IngredientEntry(
            pantryIngredient: pantryIng,
            nameController: TextEditingController(text: pantryIng.name),
            quantityController: TextEditingController(
              text: ing.quantity.toString(),
            ),
            selectedUnit: IngredientUnits.normalize(ing.unit),
          ),
        );
      }

      setState(() {
        _nameController.text = imported.name;
        _servingsController.text = imported.servings.toString();
        if (imported.instructions != null) {
          _instructionsController.text = imported.instructions!;
        }
        _sourceUrlController.text = imported.sourceUrl;
        if (imported.prepTimeMinutes != null) {
          _prepTimeController.text = imported.prepTimeMinutes.toString();
        }
        if (imported.cookTimeMinutes != null) {
          _cookTimeController.text = imported.cookTimeMinutes.toString();
        }
        if (imported.totalTimeMinutes != null) {
          _totalTimeController.text = imported.totalTimeMinutes.toString();
        }

        // Clear existing ingredients and add imported ones
        for (final entry in _ingredients) {
          entry.dispose();
        }
        _ingredients
          ..clear()
          ..addAll(entries);

        _isImporting = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Imported: ${imported.name}')));
      }
    } catch (e) {
      setState(() => _isImporting = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Import failed: $e')));
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_ingredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one ingredient')),
      );
      return;
    }

    final provider = context.read<RecipeProvider>();
    final id = _isEditing ? widget.recipe!.id : const Uuid().v4();
    final servings = int.tryParse(_servingsController.text) ?? 4;
    final prepTime = int.tryParse(_prepTimeController.text);
    final cookTime = int.tryParse(_cookTimeController.text);
    final totalTime = int.tryParse(_totalTimeController.text);

    final sourceUrl = _sourceUrlController.text.trim();
    final recipe = Recipe(
      id: id,
      name: _nameController.text.trim(),
      instructions: _instructionsController.text.trim().isEmpty
          ? null
          : _instructionsController.text.trim(),
      sourceUrl: sourceUrl.isEmpty ? null : sourceUrl,
      servings: servings,
      prepTimeMinutes: prepTime,
      cookTimeMinutes: cookTime,
      totalTimeMinutes: totalTime,
      createdAt: _isEditing ? widget.recipe!.createdAt : DateTime.now(),
    );

    final ingredients = _ingredients
        .map(
          (e) {
            final pantryIng = e.pantryIngredient;
            if (pantryIng == null) {
              throw Exception(
                'Ingredient "${e.nameController.text.trim()}" must be selected from the pantry',
              );
            }
            return RecipeIngredient(
              id: const Uuid().v4(),
              recipeId: id,
              pantryIngredientId: pantryIng.id,
              quantity: double.tryParse(e.quantityController.text) ?? 1,
              unit: e.selectedUnit,
              resolvedName: pantryIng.name,
            );
          },
        )
        .toList();

    if (_isEditing) {
      await provider.updateRecipe(recipe, ingredients);
    } else {
      await provider.addRecipe(recipe, ingredients);
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Recipe' : 'New Recipe'),
        actions: [TextButton(onPressed: _save, child: const Text('Save'))],
      ),
      body: Stack(
        children: [
          Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (!_isEditing) ...[
                  OutlinedButton.icon(
                    onPressed: _isImporting ? null : _importFromUrl,
                    icon: const Icon(Icons.link),
                    label: const Text('Import from URL or YouTube'),
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('or enter manually'),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Recipe Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _servingsController,
                  decoration: const InputDecoration(
                    labelText: 'Servings',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Required';
                    final n = int.tryParse(v);
                    if (n == null || n < 1) return 'Must be at least 1';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  'Timing (minutes, optional)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _prepTimeController,
                        decoration: const InputDecoration(
                          labelText: 'Prep',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _cookTimeController,
                        decoration: const InputDecoration(
                          labelText: 'Cook',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _totalTimeController,
                        decoration: const InputDecoration(
                          labelText: 'Total',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _sourceUrlController,
                  decoration: InputDecoration(
                    labelText: 'Source URL (optional)',
                    hintText: 'https://...',
                    border: const OutlineInputBorder(),
                    suffixIcon: _sourceUrlController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.open_in_new),
                            onPressed: () => launchUrl(
                              Uri.parse(_sourceUrlController.text),
                              mode: LaunchMode.externalApplication,
                            ),
                          )
                        : null,
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ingredients',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: _addIngredient,
                    ),
                  ],
                ),
                if (_ingredients.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No ingredients added',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ..._ingredients.asMap().entries.map((entry) {
                  final i = entry.key;
                  final ingredient = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 60,
                          child: TextFormField(
                            controller: ingredient.quantityController,
                            decoration: const InputDecoration(
                              hintText: 'Qty',
                              isDense: true,
                              border: InputBorder.none,
                            ),
                            keyboardType: TextInputType.number,
                            validator: (v) =>
                                v == null || v.isEmpty ? 'Required' : null,
                          ),
                        ),
                        const SizedBox(width: 4),
                        SizedBox(
                          width: 75,
                          child: DropdownButtonFormField<String>(
                            initialValue: ingredient.selectedUnit,
                            isDense: true,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                            ),
                            items: IngredientUnits.all
                                .map(
                                  (u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(
                                      u,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) => setState(
                              () => ingredient.selectedUnit = v ?? 'piece',
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _PantryAutocomplete(
                            controller: ingredient.nameController,
                            pantryIngredient: ingredient.pantryIngredient,
                            onSelected: (pantryIng) {
                              setState(() {
                                ingredient.pantryIngredient = pantryIng;
                                ingredient.nameController.text = pantryIng.name;
                              });
                            },
                            onAddToPantry: () async {
                              final name = ingredient.nameController.text.trim();
                              if (name.isEmpty) return;
                              final newIngredient = PantryIngredient(
                                id: const Uuid().v4(),
                                name: name,
                                categories: [PantryIngredientCategory.defaultAisle()],
                                createdAt: DateTime.now(),
                              );
                              try {
                                final added = await context
                                    .read<PantryProvider>()
                                    .addIngredient(newIngredient);
                                setState(() {
                                  ingredient.pantryIngredient = added;
                                });
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Added "$name" to pantry'),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Error: $e')),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.remove_circle_outline,
                            color: Colors.red,
                          ),
                          onPressed: () => _removeIngredient(i),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _instructionsController,
                  decoration: const InputDecoration(
                    labelText: 'Instructions (optional)',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  maxLines: null,
                  minLines: 8,
                ),
              ],
            ),
          ),
          if (_isImporting)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _IngredientEntry {
  PantryIngredient? pantryIngredient;
  final TextEditingController nameController;
  final TextEditingController quantityController;
  String selectedUnit;

  _IngredientEntry({
    this.pantryIngredient,
    TextEditingController? nameController,
    TextEditingController? quantityController,
    this.selectedUnit = 'piece',
  }) : nameController = nameController ?? TextEditingController(),
       quantityController =
           quantityController ?? TextEditingController(text: '1');

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
  }
}

class _PantryAutocomplete extends StatefulWidget {
  final TextEditingController controller;
  final PantryIngredient? pantryIngredient;
  final ValueChanged<PantryIngredient> onSelected;
  final VoidCallback onAddToPantry;

  const _PantryAutocomplete({
    required this.controller,
    required this.pantryIngredient,
    required this.onSelected,
    required this.onAddToPantry,
  });

  @override
  State<_PantryAutocomplete> createState() => _PantryAutocompleteState();
}

class _PantryAutocompleteState extends State<_PantryAutocomplete> {
  List<PantryIngredient> _suggestions = [];
  bool _showSuggestions = false;
  bool _noMatchFound = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSearchChanged);
    super.dispose();
  }

  void _onSearchChanged() {
    final text = widget.controller.text.trim();
    if (text.isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
        _noMatchFound = false;
      });
      return;
    }

    final pantryProvider = context.read<PantryProvider>();
    final results = pantryProvider.ingredients
        .where((i) => i.name.toLowerCase().contains(text.toLowerCase()))
        .take(10)
        .toList();

    setState(() {
      _suggestions = results;
      _showSuggestions = results.isNotEmpty;
      _noMatchFound = results.isEmpty && text.length >= 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: widget.controller,
          decoration: InputDecoration(
            hintText: 'Ingredient',
            isDense: true,
            border: InputBorder.none,
            suffixIcon: widget.pantryIngredient != null
                ? const Icon(Icons.check, size: 18, color: Colors.green)
                : null,
          ),
          validator: (v) => v == null || v.trim().isEmpty
              ? 'Required'
              : widget.pantryIngredient == null
                  ? 'Select from pantry'
                  : null,
          onChanged: (_) {
            // Override listener to trigger rebuild
          },
        ),
        if (_showSuggestions)
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                ..._suggestions.map(
                  (s) => Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      dense: true,
                      title: Text(s.name),
                      subtitle: s.categories.isNotEmpty
                          ? Text(
                              s.categories.first,
                              style: const TextStyle(fontSize: 11),
                            )
                          : null,
                      onTap: () {
                        widget.onSelected(s);
                        setState(() {
                          _showSuggestions = false;
                          _noMatchFound = false;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_noMatchFound)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: InkWell(
              onTap: widget.onAddToPantry,
              child: Row(
                children: [
                  const Icon(Icons.add_circle_outline,
                      size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    'Add "${widget.controller.text.trim()}" to Pantry',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
