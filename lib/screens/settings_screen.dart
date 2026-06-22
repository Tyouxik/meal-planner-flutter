import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../models/grocery_calculation_method.dart';
import '../models/template.dart';
import '../db/database_helper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<Template> _templates = [];
  final Map<String, int> _mealCounts = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final templates = await DatabaseHelper.instance.getTemplates();
    final counts = <String, int>{};
    for (final t in templates) {
      counts[t.id] = await DatabaseHelper.instance.getTemplateMealCount(t.id);
    }
    if (mounted) {
      setState(() {
        _templates = templates;
        _mealCounts.clear();
        _mealCounts.addAll(counts);
        _loading = false;
      });
    }
  }

  Future<void> _deleteTemplate(Template template) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete template?'),
        content: Text('Delete "${template.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper.instance.deleteTemplate(template.id);
      await _loadTemplates();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Template "${template.name}" deleted')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Household', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.people),
                title: const Text('Number of people'),
                subtitle: Text('${settings.householdSize}'),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    IconButton.filled(
                      onPressed: settings.householdSize > 1
                          ? () => settings.setHouseholdSize(
                              settings.householdSize - 1,
                            )
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          '${settings.householdSize}',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                    ),
                    IconButton.filled(
                      onPressed: settings.householdSize < 20
                          ? () => settings.setHouseholdSize(
                              settings.householdSize + 1,
                            )
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Default servings when adding meals to your plan.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              Text(
                'Grocery Calculation',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SegmentedButton<GroceryCalculationMethod>(
                segments: GroceryCalculationMethod.values.map((method) {
                  return ButtonSegment<GroceryCalculationMethod>(
                    value: method,
                    label: Text(method.name),
                    tooltip: method.description,
                  );
                }).toList(),
                selected: {settings.groceryCalculationMethod},
                onSelectionChanged: (selected) {
                  if (selected.isNotEmpty) {
                    settings.setGroceryCalculationMethod(selected.first);
                  }
                },
              ),
              const SizedBox(height: 8),
              Text(
                GroceryCalculationMethod.values
                    .firstWhere((m) => m == settings.groceryCalculationMethod)
                    .description,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Templates',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _loadTemplates,
                    tooltip: 'Refresh',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_templates.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No templates yet. Save a week as template from the Meal Planner.',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              else
                ..._templates.map(
                  (template) => ListTile(
                    leading: const Icon(Icons.bookmark_outline),
                    title: Text(template.name),
                    subtitle: Text('${_mealCounts[template.id] ?? 0} meals'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteTemplate(template),
                      tooltip: 'Delete template',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
