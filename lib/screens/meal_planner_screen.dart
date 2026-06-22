import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../providers/meal_plan_provider.dart';
import '../providers/recipe_provider.dart';
import '../providers/grocery_provider.dart';
import '../providers/settings_provider.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../models/template.dart';
import '../db/database_helper.dart';
import 'recipe_detail_screen.dart';
import 'cook_screen.dart';

class MealPlannerScreen extends StatefulWidget {
  const MealPlannerScreen({super.key});

  @override
  State<MealPlannerScreen> createState() => _MealPlannerScreenState();
}

class _MealPlannerScreenState extends State<MealPlannerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MealPlanProvider>().loadMealPlans();
      context.read<RecipeProvider>().loadRecipes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meal Planner'),
        actions: [
          Consumer<MealPlanProvider>(
            builder: (context, provider, _) {
              final currentWeekStart = _getWeekStart(DateTime.now());
              final isCurrentWeek = provider.weekStart == currentWeekStart;
              if (isCurrentWeek) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.today_outlined),
                tooltip: 'Go to current week',
                onPressed: provider.goToCurrentWeek,
              );
            },
          ),
          Consumer2<MealPlanProvider, SettingsProvider>(
            builder: (context, mealPlan, settings, _) {
              return IconButton(
                icon: const Icon(Icons.list_alt_outlined),
                tooltip: 'Generate grocery list',
                onPressed: () =>
                    _generateGroceryList(context, mealPlan, settings),
              );
            },
          ),
          Consumer<MealPlanProvider>(
            builder: (context, provider, _) {
              return IconButton(
                icon: const Icon(Icons.restaurant),
                tooltip: 'Cook this week',
                onPressed: provider.mealPlans.isEmpty
                    ? null
                    : () => _openCookScreen(context, provider),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.bookmark_outline),
            tooltip: 'Templates',
            onSelected: _handleMenuAction,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'save_template',
                child: ListTile(
                  leading: Icon(Icons.bookmark_add, size: 20),
                  title: Text('Save this week as template'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'apply_template',
                child: ListTile(
                  leading: Icon(Icons.playlist_add, size: 20),
                  title: Text('Apply template'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Clear week',
            onPressed: _confirmClearWeek,
          ),
        ],
      ),
      body: Consumer2<MealPlanProvider, RecipeProvider>(
        builder: (context, mealPlan, recipes, _) {
          return Column(
            children: [
              _buildWeekSelector(context, mealPlan),
              _buildWeeklySummary(context, mealPlan, recipes.recipes),
              Expanded(
                child: _buildWeekGrid(context, mealPlan, recipes.recipes),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWeekSelector(BuildContext context, MealPlanProvider provider) {
    final formatter = DateFormat('MMM d');
    final end = provider.weekStart.add(const Duration(days: 6));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: provider.previousWeek,
          ),
          TextButton(
            onPressed: provider.goToCurrentWeek,
            child: Text(
              '${formatter.format(provider.weekStart)} – ${formatter.format(end)}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: provider.nextWeek,
          ),
        ],
      ),
    );
  }

  static DateTime _getWeekStart(DateTime date) {
    return DateTime(
      date.year,
      date.month,
      date.day,
    ).subtract(Duration(days: date.weekday - 1));
  }

  Widget _buildWeeklySummary(
    BuildContext context,
    MealPlanProvider provider,
    List<Recipe> recipes,
  ) {
    final plans = provider.mealPlans;
    if (plans.isEmpty) return const SizedBox.shrink();

    // Aggregate by recipe: recipeId -> total servings
    final Map<String, int> recipeServings = {};
    for (final plan in plans) {
      recipeServings[plan.recipeId] =
          (recipeServings[plan.recipeId] ?? 0) + plan.servings;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This Week',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: recipeServings.entries.map((entry) {
                  final recipe = recipes.firstWhere(
                    (r) => r.id == entry.key,
                    orElse: () => Recipe(
                      id: '',
                      name: 'Unknown',
                      servings: 1,
                      createdAt: DateTime.now(),
                    ),
                  );
                  return ActionChip(
                    label: Text(
                      '${recipe.name} (${entry.value})',
                      style: const TextStyle(fontSize: 13),
                    ),
                    onPressed: () => _openRecipeDetail(context, recipe),
                    visualDensity: VisualDensity.compact,
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeekGrid(
    BuildContext context,
    MealPlanProvider provider,
    List<Recipe> recipes,
  ) {
    return ListView.builder(
      itemCount: 7,
      itemBuilder: (context, dayIndex) {
        final date = provider.weekStart.add(Duration(days: dayIndex));
        final dayName = DateFormat('EEEE').format(date);
        final dayDate = DateFormat('MMM d').format(date);
        final plans = provider.getPlansForDay(date);

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: ExpansionTile(
            title: Text(
              '$dayName, $dayDate',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            initiallyExpanded: dayIndex == 0,
            children: MealType.values.map((mealType) {
              final mealPlans = plans
                  .where((p) => p.mealType == mealType)
                  .toList();

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _mealTypeIcon(mealType),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (mealPlans.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                mealType.label,
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              ...mealPlans.map(
                                (plan) => InputChip(
                                  label: Text(
                                    '${_getRecipeName(plan.recipeId, recipes)} (${plan.servings})',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  deleteIcon: const Icon(Icons.close, size: 16),
                                  onDeleted: () =>
                                      provider.removeMealPlan(plan.id),
                                  onPressed: () => _showServingsDialog(
                                    context,
                                    plan,
                                    recipes,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                              ActionChip(
                                label: const Icon(Icons.add, size: 18),
                                onPressed: () => _showRecipePicker(
                                  context,
                                  date,
                                  mealType,
                                  recipes,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  String _getRecipeName(String recipeId, List<Recipe> recipes) {
    final recipe = recipes.where((r) => r.id == recipeId);
    return recipe.isNotEmpty ? recipe.first.name : 'Unknown recipe';
  }

  Widget _mealTypeIcon(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return const Icon(Icons.wb_sunny_outlined, size: 20);
      case MealType.lunch:
        return const Icon(Icons.restaurant_outlined, size: 20);
      case MealType.dinner:
        return const Icon(Icons.nights_stay_outlined, size: 20);
    }
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'copy_previous':
        _copyFromPreviousWeek();
        break;
      case 'save_template':
        _saveAsTemplate();
        break;
      case 'apply_template':
        _applyTemplate();
        break;
    }
  }

  void _copyFromPreviousWeek() async {
    final db = DatabaseHelper.instance;
    final mealPlan = context.read<MealPlanProvider>();
    final weekStart = mealPlan.weekStart;
    final previousWeekStart = weekStart.subtract(const Duration(days: 7));

    final previousMeals = await db.getMealPlansForWeek(previousWeekStart);
    if (previousMeals.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No meals in the previous week')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      // ignore: use_build_context_synchronously
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Copy from previous week?'),
        content: const Text('This will replace all meals in the current week.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Copy'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await db.clearMealPlanForWeek(weekStart);

    for (final meal in previousMeals) {
      final newDate = weekStart.add(Duration(days: meal.date.weekday - 1));
      final newPlan = MealPlan(
        id: const Uuid().v4(),
        recipeId: meal.recipeId,
        date: newDate,
        mealType: meal.mealType,
        servings: meal.servings,
      );
      await db.insertMealPlan(newPlan);
    }

    await mealPlan.loadMealPlans();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Copied from previous week!')),
      );
    }
  }

  void _saveAsTemplate() async {
    final mealPlan = context.read<MealPlanProvider>();
    final meals = mealPlan.mealPlans;
    if (meals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No meals to save this week')),
      );
      return;
    }

    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save as template'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Template name',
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
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (name == null || name.isEmpty) return;

    final templateMeals = meals.map((m) {
      final meal = TemplateMeal(
        id: const Uuid().v4(),
        templateId: '', // Will be set below
        dayOfWeek: m.date.weekday,
        recipeId: m.recipeId,
        mealType: m.mealType,
        servings: m.servings,
      );
      return meal.toMap();
    }).toList();

    await DatabaseHelper.instance.saveTemplate(name, templateMeals);

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Template "$name" saved!')));
    }
  }

  void _applyTemplate() async {
    final templates = await DatabaseHelper.instance.getTemplates();
    if (!mounted) return;
    if (templates.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No saved templates')));
      return;
    }

    // Build a map of template -> meal count
    final mealCounts = <String, int>{};
    for (final t in templates) {
      mealCounts[t.id] = await DatabaseHelper.instance.getTemplateMealCount(
        t.id,
      );
    }

    // Get recipes for displaying in template info
    final recipes = context.read<RecipeProvider>().recipes;

    final selected = await showDialog<Template>(
      context: context,
      builder: (ctx) => _TemplateSelectionDialog(
        templates: templates,
        mealCounts: mealCounts,
        recipes: recipes,
      ),
    );

    if (selected == null) return;

    // ignore: use_build_context_synchronously
    final confirmed = await showDialog<bool>(
      // ignore: use_build_context_synchronously
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apply template?'),
        content: const Text('This will replace all meals in the current week.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    final db = DatabaseHelper.instance;
    final mealPlan = context.read<MealPlanProvider>();
    final weekStart = mealPlan.weekStart;

    await db.clearMealPlanForWeek(weekStart);

    final templateMeals = await db.getTemplateMeals(selected.id);
    for (final tm in templateMeals) {
      final date = weekStart.add(Duration(days: tm.dayOfWeek - 1));
      final newPlan = MealPlan(
        id: const Uuid().v4(),
        recipeId: tm.recipeId,
        date: date,
        mealType: tm.mealType,
        servings: tm.servings,
      );
      await db.insertMealPlan(newPlan);
    }

    await mealPlan.loadMealPlans();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Applied template "${selected.name}"!')),
      );
    }
  }

  void _openRecipeDetail(BuildContext context, Recipe recipe) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
    );
  }

  void _showRecipePicker(
    BuildContext context,
    DateTime date,
    MealType mealType,
    List<Recipe> recipes,
  ) {
    if (recipes.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Add some recipes first!')));
      return;
    }

    final householdSize = context.read<SettingsProvider>().householdSize;
    final searchController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final query = searchController.text.toLowerCase();
          final filteredRecipes = query.isEmpty
              ? recipes
              : recipes
                    .where((r) => r.name.toLowerCase().contains(query))
                    .toList();

          return DraggableScrollableSheet(
            initialChildSize: 0.6,
            minChildSize: 0.3,
            maxChildSize: 0.9,
            expand: false,
            builder: (_, scrollController) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select ${mealType.label}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: searchController,
                          decoration: const InputDecoration(
                            hintText: 'Search recipes...',
                            prefixIcon: Icon(Icons.search),
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: filteredRecipes.isEmpty
                        ? const Center(
                            child: Text(
                              'No recipes found',
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: filteredRecipes.length,
                            itemBuilder: (_, index) {
                              final recipe = filteredRecipes[index];
                              return ListTile(
                                title: Text(recipe.name),
                                subtitle: Text('$householdSize servings'),
                                onTap: () {
                                  final provider = context
                                      .read<MealPlanProvider>();
                                  Navigator.pop(ctx);
                                  final plan = MealPlan(
                                    id: const Uuid().v4(),
                                    recipeId: recipe.id,
                                    date: date,
                                    mealType: mealType,
                                    servings: householdSize,
                                  );
                                  provider.addMealPlan(plan);
                                },
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  void _showServingsDialog(
    BuildContext context,
    MealPlan plan,
    List<Recipe> recipes,
  ) {
    final recipe = recipes.firstWhere(
      (r) => r.id == plan.recipeId,
      orElse: () => Recipe(
        id: '',
        name: 'Unknown',
        servings: 1,
        createdAt: DateTime.now(),
      ),
    );
    int servings = plan.servings;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${recipe.name} - Servings'),
        content: StatefulBuilder(
          builder: (ctx, setState) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: servings > 1
                    ? () => setState(() => servings--)
                    : null,
              ),
              Text(
                '$servings',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => setState(() => servings++),
              ),
              const SizedBox(width: 8),
              const Text('servings'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final provider = context.read<MealPlanProvider>();
              Navigator.pop(ctx);
              provider.updateMealPlanServings(plan.id, servings);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _generateGroceryList(
    BuildContext context,
    MealPlanProvider mealPlan,
    SettingsProvider settings,
  ) {
    context.read<GroceryProvider>().generateFromWeek(
      mealPlan.weekStart,
      calculationMethod: settings.groceryCalculationMethod,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Grocery list generated!')));
  }

  void _openCookScreen(BuildContext context, MealPlanProvider provider) {
    // Build recipe IDs and servings from current week's meal plans
    final Set<String> recipeIds = {};
    final Map<String, int> mealPlanServings = {};
    for (final plan in provider.mealPlans) {
      recipeIds.add(plan.recipeId);
      mealPlanServings[plan.recipeId] =
          (mealPlanServings[plan.recipeId] ?? 0) + plan.servings;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CookScreen(
          filterRecipeIds: recipeIds,
          mealPlanServings: mealPlanServings,
        ),
      ),
    );
  }

  void _confirmClearWeek() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear this week?'),
        content: const Text('Remove all planned meals for this week?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<MealPlanProvider>().clearWeek();
              Navigator.pop(ctx);
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

// Dialog for template selection with delete capability
class _TemplateSelectionDialog extends StatelessWidget {
  final List<Template> templates;
  final Map<String, int> mealCounts;
  final List<Recipe> recipes;

  const _TemplateSelectionDialog({
    required this.templates,
    required this.mealCounts,
    required this.recipes,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Apply template'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: templates.length,
          itemBuilder: (_, index) {
            final template = templates[index];
            return ListTile(
              title: Text(template.name),
              subtitle: Text('${mealCounts[template.id]} meals'),
              trailing: IconButton(
                icon: const Icon(Icons.info_outline, size: 20),
                onPressed: () async {
                  final templateMeals = await DatabaseHelper.instance
                      .getTemplateMeals(template.id);
                  if (!context.mounted) return;

                  // Group by recipe
                  final Map<String, List<TemplateMeal>> grouped = {};
                  for (final tm in templateMeals) {
                    grouped.putIfAbsent(tm.recipeId, () => []).add(tm);
                  }

                  // Sort by recipe name
                  final sortedEntries = grouped.entries.toList()
                    ..sort((a, b) {
                      final nameA = recipes
                          .firstWhere(
                            (r) => r.id == a.key,
                            orElse: () => Recipe(
                              id: '',
                              name: 'Unknown',
                              servings: 1,
                              createdAt: DateTime.now(),
                            ),
                          )
                          .name;
                      final nameB = recipes
                          .firstWhere(
                            (r) => r.id == b.key,
                            orElse: () => Recipe(
                              id: '',
                              name: 'Unknown',
                              servings: 1,
                              createdAt: DateTime.now(),
                            ),
                          )
                          .name;
                      return nameA.compareTo(nameB);
                    });

                  if (!context.mounted) return;
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(template.name),
                      content: SizedBox(
                        width: double.maxFinite,
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: sortedEntries.length,
                          itemBuilder: (_, i) {
                            final entry = sortedEntries[i];
                            final recipe = recipes.firstWhere(
                              (r) => r.id == entry.key,
                              orElse: () => Recipe(
                                id: '',
                                name: 'Unknown recipe',
                                servings: 1,
                                createdAt: DateTime.now(),
                              ),
                            );
                            final meals = entry.value;
                            final servings = meals.first.servings;
                            final days =
                                meals.map((m) => _dayName(m.dayOfWeek)).toList()
                                  ..sort(
                                    (a, b) =>
                                        _dayOrder(a).compareTo(_dayOrder(b)),
                                  );
                            final daysStr = days.join(', ');
                            return ListTile(
                              title: Text(recipe.name),
                              subtitle: Text('$servings servings - $daysStr'),
                            );
                          },
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  );
                },
              ),
              onTap: () => Navigator.pop(context, template),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Widget _mealTypeIcon(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return const Icon(Icons.wb_sunny_outlined, size: 18);
      case MealType.lunch:
        return const Icon(Icons.restaurant_outlined, size: 18);
      case MealType.dinner:
        return const Icon(Icons.nights_stay_outlined, size: 18);
    }
  }

  String _dayName(int dayOfWeek) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[dayOfWeek - 1];
  }

  int _dayOrder(String day) {
    const order = {
      'Monday': 1,
      'Tuesday': 2,
      'Wednesday': 3,
      'Thursday': 4,
      'Friday': 5,
      'Saturday': 6,
      'Sunday': 7,
    };
    return order[day] ?? 7;
  }
}
