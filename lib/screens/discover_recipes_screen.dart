import 'package:flutter/material.dart';
import '../services/meal_db_service.dart';
import 'recipe_detail_view_screen.dart';

class DiscoverRecipesScreen extends StatefulWidget {
  const DiscoverRecipesScreen({super.key});

  @override
  State<DiscoverRecipesScreen> createState() => _DiscoverRecipesScreenState();
}

class _DiscoverRecipesScreenState extends State<DiscoverRecipesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();

  List<MealDbRecipe> _recipes = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);

    // Load random recipes on first load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRandomRecipes();
    });
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;

    if (_tabController.index == 1 && _searchQuery.isEmpty) {
      _loadRandomRecipes();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchRecipes() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _searchQuery = query;
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await MealDbService.searchRecipes(query);
      setState(() {
        _recipes = results;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = _getUserFriendlyError(e);
        _isLoading = false;
      });
    }
  }

  Future<void> _loadRandomRecipes() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await MealDbService.getRandomRecipes(count: 10);
      setState(() {
        _recipes = results;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = _getUserFriendlyError(e);
        _isLoading = false;
      });
    }
  }

  String _getUserFriendlyError(dynamic e) {
    final errorStr = e.toString().toLowerCase();
    if (errorStr.contains('failed host lookup') ||
        errorStr.contains('socketexception') ||
        errorStr.contains('handshake exception') ||
        (errorStr.contains('connection') && errorStr.contains('failed')) ||
        (errorStr.contains('network') && errorStr.contains('error'))) {
      return 'No internet connection. Please check your network and try again.';
    }
    return 'Something went wrong. Please try again.';
  }

  void _openRecipeDetail(MealDbRecipe recipe) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeDetailViewScreen(recipe: recipe)),
    );
  }

  void _loadRecipes() {
    if (_searchQuery.isNotEmpty) {
      _searchRecipes();
    } else {
      _loadRandomRecipes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover Recipes'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Search'),
            Tab(text: 'Random'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [_buildSearchTab(), _buildRandomTab()],
        ),
      ),
    );
  }

  Widget _buildSearchTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search recipes...',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
            onSubmitted: (_) => _searchRecipes(),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(child: _buildRecipeList()),
      ],
    );
  }

  Widget _buildRandomTab() {
    return _buildRecipeList(
      showRefreshButton: true,
      onRefresh: _loadRandomRecipes,
    );
  }

  Widget _buildRecipeList({
    bool showRefreshButton = false,
    VoidCallback? onRefresh,
  }) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _loadRecipes, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_recipes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No recipes found',
              style: TextStyle(color: Colors.grey),
            ),
            if (showRefreshButton) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Load More'),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _recipes.length + (showRefreshButton ? 1 : 0),
      itemBuilder: (context, index) {
        if (showRefreshButton && index == _recipes.length) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _loadRandomRecipes,
                icon: const Icon(Icons.refresh),
                label: const Text('Load More Recipes'),
              ),
            ),
          );
        }

        final recipe = _recipes[index];
        return _RecipeCard(
          recipe: recipe,
          onTap: () => _openRecipeDetail(recipe),
        );
      },
    );
  }
}

class _RecipeCard extends StatelessWidget {
  final MealDbRecipe recipe;
  final VoidCallback onTap;

  const _RecipeCard({required this.recipe, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (recipe.image != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    recipe.image!,
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 80,
                      height: 80,
                      color: Colors.grey[200],
                      child: const Icon(Icons.restaurant, color: Colors.grey),
                    ),
                  ),
                )
              else
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.restaurant, color: Colors.grey),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (recipe.category != null) ...[
                          const Icon(
                            Icons.category,
                            size: 14,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              recipe.category!,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        if (recipe.area != null) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.place, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              recipe.area!,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${recipe.ingredients.length} ingredients',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
