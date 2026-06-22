import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/grocery_provider.dart';
import '../providers/meal_plan_provider.dart';
import '../providers/settings_provider.dart';

class GroceryListScreen extends StatefulWidget {
  const GroceryListScreen({super.key});

  @override
  State<GroceryListScreen> createState() => _GroceryListScreenState();
}

class _GroceryListScreenState extends State<GroceryListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GroceryProvider>().loadItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Grocery List'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear list',
            onPressed: _confirmClear,
          ),
        ],
      ),
      body: Consumer<GroceryProvider>(
        builder: (context, provider, _) {
          if (provider.items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.shopping_cart_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No grocery items',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  const Text('Generate a list from your meal plan'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _generateList,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Generate from this week'),
                  ),
                ],
              ),
            );
          }

          final checked = provider.items.where((i) => i.checked).length;
          final total = provider.items.length;

          return Column(
            children: [
              LinearProgressIndicator(
                value: total > 0 ? checked / total : 0,
                backgroundColor: Colors.grey[200],
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('$checked of $total items checked'),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: provider.items.length,
                  itemBuilder: (context, index) {
                    final item = provider.items[index];
                    return CheckboxListTile(
                      value: item.checked,
                      onChanged: (v) =>
                          provider.toggleItem(item.id, v ?? false),
                      title: Text(
                        item.name,
                        style: TextStyle(
                          decoration: item.checked
                              ? TextDecoration.lineThrough
                              : null,
                          color: item.checked ? Colors.grey : null,
                        ),
                      ),
                      subtitle: Text(
                        '${item.quantity % 1 == 0 ? item.quantity.toInt() : item.quantity.toStringAsFixed(1)} ${item.unit}',
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _generateList,
        icon: const Icon(Icons.refresh),
        label: const Text('Regenerate'),
      ),
    );
  }

  void _generateList() {
    final weekStart = context.read<MealPlanProvider>().weekStart;
    final calculationMethod = context
        .read<SettingsProvider>()
        .groceryCalculationMethod;
    context.read<GroceryProvider>().generateFromWeek(
      weekStart,
      calculationMethod: calculationMethod,
    );
  }

  void _confirmClear() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear grocery list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<GroceryProvider>().clearList();
              Navigator.pop(ctx);
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
