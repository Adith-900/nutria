import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/diet_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_modal.dart';

// ==========================================
// FOOD EXPLORER SCREEN
// ==========================================
class FoodExplorerScreen extends StatefulWidget {
  final String? initialSearch;
  final String? initialCategory;
  const FoodExplorerScreen({super.key, this.initialSearch, this.initialCategory});

  @override
  State<FoodExplorerScreen> createState() => _FoodExplorerScreenState();
}

class _FoodExplorerScreenState extends State<FoodExplorerScreen> {
  final _searchController = TextEditingController();
  String? _selectedCategory;

  final List<String> _categories = [
    "FRUITS",
    "VEGETABLES",
    "GRAINS",
    "DAIRY",
    "MEAT",
    "SEAFOOD",
    "NUTS",
    "SEEDS",
    "BEVERAGES"
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    if (widget.initialSearch != null) {
      _searchController.text = widget.initialSearch!;
    }
    Future.microtask(() {
      if (!mounted) return;
      Provider.of<DietProvider>(context, listen: false).fetchFoods(
        search: widget.initialSearch,
        category: widget.initialCategory,
      );
    });
  }

  @override
  void didUpdateWidget(covariant FoodExplorerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSearch != oldWidget.initialSearch || widget.initialCategory != oldWidget.initialCategory) {
      setState(() {
        _selectedCategory = widget.initialCategory;
        if (widget.initialSearch != null) {
          _searchController.text = widget.initialSearch!;
        } else {
          _searchController.clear();
        }
      });
      Provider.of<DietProvider>(context, listen: false).fetchFoods(
        search: widget.initialSearch,
        category: widget.initialCategory,
      );
    }
  }

  void _onFilterChanged() {
    Provider.of<DietProvider>(context, listen: false).fetchFoods(
      search: _searchController.text.trim().isNotEmpty ? _searchController.text.trim() : null,
      category: _selectedCategory,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dietProvider = Provider.of<DietProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Food Explorer"),
      ),
      body: Column(
        children: [
          // Search & Filters
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: "Search foods (e.g., Apple, Salmon...)",
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _onFilterChanged();
                            },
                          )
                        : null,
                  ),
                  onChanged: (val) => _onFilterChanged(),
                ),
                const SizedBox(height: 12),
                
                // Category Filter chips (horizontal scroll)
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: const Text("All Categories"),
                          selected: _selectedCategory == null,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _selectedCategory = null;
                              });
                              _onFilterChanged();
                            }
                          },
                        ),
                      ),
                      ..._categories.map((cat) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text(cat[0] + cat.substring(1).toLowerCase()),
                            selected: _selectedCategory == cat,
                            onSelected: (selected) {
                              setState(() {
                                _selectedCategory = selected ? cat : null;
                              });
                              _onFilterChanged();
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Food Grid List
          Expanded(
            child: dietProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : dietProvider.foods.isEmpty
                    ? const Center(child: Text("No foods found."))
                    : GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 200,
                          childAspectRatio: 0.8,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: dietProvider.foods.length,
                        itemBuilder: (context, index) {
                          final food = dietProvider.foods[index];
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => FoodDetailScreen(foodId: food['id']),
                                  ),
                                );
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Mock Image background placeholder
                                  Expanded(
                                    child: Container(
                                      color: theme.primaryColor.withValues(alpha: 0.1),
                                      child: Icon(
                                        Icons.restaurant,
                                        size: 40,
                                        color: theme.primaryColor.withValues(alpha: 0.6),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          food['name'],
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          "${double.tryParse(food['calories'].toString())?.toInt() ?? 0} kcal / ${food['serving_size']}",
                                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          "P: ${food['protein']}g | C: ${food['carbohydrates']}g",
                                          style: TextStyle(fontSize: 11, color: theme.primaryColor),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// FOOD DETAIL SCREEN
// ==========================================
class FoodDetailScreen extends StatefulWidget {
  final int foodId;
  const FoodDetailScreen({super.key, required this.foodId});

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      Provider.of<DietProvider>(context, listen: false).fetchFoodDetail(widget.foodId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final dietProvider = Provider.of<DietProvider>(context);
    final theme = Theme.of(context);
    final food = dietProvider.selectedFood;

    return Scaffold(
      appBar: AppBar(
        title: Text(food != null ? food['name'] : "Loading Food..."),
        actions: [
          if (food != null)
            IconButton(
              icon: Icon(
                _isFavorite ? Icons.favorite : Icons.favorite_border,
                color: _isFavorite ? Colors.red : null,
              ),
              onPressed: () {
                final auth = Provider.of<AuthProvider>(context, listen: false);
                if (!auth.isAuthenticated) {
                  showAuthRequiredDialog(context);
                } else {
                  setState(() {
                    _isFavorite = !_isFavorite;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_isFavorite ? "Added to Favorites!" : "Removed from Favorites!"),
                      backgroundColor: _isFavorite ? Colors.green : Colors.grey[700],
                      duration: const Duration(seconds: 1),
                    ),
                  );
                }
              },
            ),
        ],
      ),
      body: dietProvider.isLoading || food == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Text(food['name'], style: theme.textTheme.titleLarge),
                  Text("Category: ${food['category']} | Serving Size: ${food['serving_size']}", style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 20),

                  // Nutrition Dashboard Card
                  Card(
                    elevation: 0,
                    color: theme.primaryColor.withValues(alpha: 0.05),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: theme.primaryColor.withValues(alpha: 0.2)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          const Text(
                            "Calorie & Macronutrient Content",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildMacroCol("Calories", "${double.tryParse(food['calories'].toString())?.toInt() ?? 0}", "kcal", Colors.orange),
                              _buildMacroCol("Carbs", "${food['carbohydrates']}", "g", Colors.purple),
                              _buildMacroCol("Protein", "${food['protein']}", "g", const Color(0xFF10B981)),
                              _buildMacroCol("Fat", "${food['fat']}", "g", Colors.red),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Micronutrient specifications
                  Text("Micronutrients & Vitamins", style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Column(
                        children: [
                          _buildMicroRow("Fiber", "${food['fiber'] ?? '0.0'} g"),
                          _buildMicroRow("Sugar", "${food['sugar'] ?? '0.0'} g"),
                          _buildMicroRow("Sodium", "${food['sodium'] ?? '0.0'} mg"),
                          _buildMicroRow("Potassium", "${food['potassium'] ?? '0.0'} mg"),
                          _buildMicroRow("Calcium", "${food['calcium'] ?? '0.0'} mg"),
                          _buildMicroRow("Iron", "${food['iron'] ?? '0.0'} mg"),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Detailed Vitamins/Minerals JSON
                  if (food['vitamins'] != null && (food['vitamins'] as Map).isNotEmpty) ...[
                    Text("Vitamins Included", style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: (food['vitamins'] as Map).entries.map((entry) {
                        return Chip(
                          avatar: const Icon(Icons.bolt, size: 16, color: Colors.amber),
                          label: Text("Vit ${entry.key}: ${entry.value}% RDA"),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildMacroCol(String label, String value, String unit, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          "$label ($unit)",
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildMicroRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

