import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../providers/ai_diet_provider.dart';
import '../providers/auth_provider.dart';

class DietPlanHistoryScreen extends StatefulWidget {
  const DietPlanHistoryScreen({super.key});

  @override
  State<DietPlanHistoryScreen> createState() => _DietPlanHistoryScreenState();
}

class _DietPlanHistoryScreenState extends State<DietPlanHistoryScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.isAuthenticated) {
        Provider.of<AIDietProvider>(context, listen: false).fetchPlanHistory();
      }
    });
  }

  Future<void> _refresh() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.isAuthenticated) {
      await Provider.of<AIDietProvider>(context, listen: false).fetchPlanHistory();
    }
  }

  // Format date helper
  String _formatSavedDate(dynamic rawDate) {
    if (rawDate == null) return "Recently";
    try {
      final dt = DateTime.parse(rawDate.toString()).toLocal();
      return DateFormat('d MMMM yyyy').format(dt);
    } catch (_) {
      return rawDate.toString().substring(0, 10);
    }
  }

  // Helper to extract meal map from plan_data
  Map<String, dynamic> _extractMeals(Map<String, dynamic>? planData) {
    if (planData == null) return {};
    if (planData['meal_plan'] is Map<String, dynamic>) {
      return planData['meal_plan'] as Map<String, dynamic>;
    }
    if (planData['Day 1'] is Map<String, dynamic>) {
      return planData['Day 1'] as Map<String, dynamic>;
    }
    return planData;
  }

  // Helper to calculate total calories if not explicitly saved
  double _getCalories(Map<String, dynamic>? planData, Map<String, dynamic> meals) {
    if (planData != null && planData['daily_calories'] != null) {
      return (planData['daily_calories'] as num).toDouble();
    }
    double total = 0.0;
    for (final mealKey in ['breakfast', 'morning_snack', 'lunch', 'evening_snack', 'dinner']) {
      final items = meals[mealKey];
      if (items is List) {
        for (final item in items) {
          if (item is Map && item['calories'] != null) {
            total += (item['calories'] as num).toDouble();
          }
        }
      }
    }
    return total;
  }

  // Count non-empty meals
  int _countMeals(Map<String, dynamic> meals) {
    int count = 0;
    for (final mealKey in ['breakfast', 'morning_snack', 'lunch', 'evening_snack', 'dinner']) {
      final items = meals[mealKey];
      if (items is List && items.isNotEmpty) {
        count++;
      }
    }
    return count > 0 ? count : 5;
  }

  // Format goal text
  String _formatGoal(dynamic goal) {
    if (goal == null) return "Maintenance";
    final g = goal.toString().replaceAll('_', ' ').toLowerCase();
    return g.split(' ').map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '').join(' ');
  }

  // Format condition text
  String _formatCondition(dynamic conditions) {
    if (conditions == null) return "None";
    if (conditions is List && conditions.isNotEmpty) {
      return conditions.map((c) => c.toString()).join(', ');
    }
    if (conditions is String && conditions.isNotEmpty) {
      return conditions;
    }
    return "None";
  }

  // Format dietary preference text
  String _formatDietPreference(dynamic pref) {
    if (pref == null || pref == "NONE") return "Non-Vegetarian";
    final p = pref.toString().replaceAll('_', ' ').toLowerCase();
    return p.split(' ').map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '').join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = Provider.of<AuthProvider>(context);
    final dietProvider = Provider.of<AIDietProvider>(context);

    // Unauthenticated state
    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Diet Plan History"),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Card(
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.lock_outline, size: 48, color: theme.primaryColor),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Authentication Required",
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Please sign in to view your saved diet plan history and personalized nutrition plans.",
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pushNamed(context, '/login');
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        child: const Text("Sign In"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final isLoading = dietProvider.isLoadingHistory;
    final historyError = dietProvider.historyError;
    final plans = dietProvider.planHistory;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Diet Plan History"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: "Refresh",
            onPressed: isLoading ? null : _refresh,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: theme.primaryColor,
        child: Builder(
          builder: (context) {
            if (isLoading && plans.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SpinKitFadingCircle(
                      color: theme.primaryColor,
                      size: 48.0,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Loading saved plans...",
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              );
            }

            if (historyError != null && plans.isEmpty) {
              return Center(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 56, color: theme.colorScheme.error),
                      const SizedBox(height: 16),
                      Text(
                        "Unable to load history",
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        historyError,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh),
                        label: const Text("Retry"),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (plans.isEmpty) {
              return Center(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(32.0),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: theme.primaryColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.bookmark_border_rounded,
                            size: 64,
                            color: theme.primaryColor,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          "No saved plans yet",
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Your saved AI diet plans will appear here.",
                          style: theme.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 28),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pushNamed(context, '/ai-diet-planner');
                          },
                          icon: const Icon(Icons.auto_awesome),
                          label: const Text("Create Diet Plan"),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16.0),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: plans.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final plan = plans[index] as Map<String, dynamic>;
                final planData = plan['plan_data'] is Map<String, dynamic>
                    ? plan['plan_data'] as Map<String, dynamic>
                    : null;
                final meals = _extractMeals(planData);
                final savedDate = _formatSavedDate(plan['created_at'] ?? plan['start_date']);
                final calories = _getCalories(planData, meals);
                final mealCount = _countMeals(meals);
                final goal = _formatGoal(planData?['goal']);
                final condition = _formatCondition(planData?['disease_conditions']);
                final dietPref = _formatDietPreference(planData?['dietary_preference']);

                return Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header: Title & Saved Date Badge
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.auto_awesome, color: theme.primaryColor, size: 24),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    plan['name'] ?? "AI Diet Plan",
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(Icons.calendar_today_outlined, size: 14, color: theme.textTheme.bodyMedium?.color),
                                      const SizedBox(width: 4),
                                      Text(
                                        "Saved: $savedDate",
                                        style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 16),

                        // Summary Info Grid/Rows
                        Wrap(
                          spacing: 16,
                          runSpacing: 12,
                          children: [
                            _buildInfoChip(
                              theme,
                              icon: Icons.flag_outlined,
                              label: "Goal",
                              value: goal,
                            ),
                            _buildInfoChip(
                              theme,
                              icon: Icons.health_and_safety_outlined,
                              label: "Condition",
                              value: condition,
                            ),
                            _buildInfoChip(
                              theme,
                              icon: Icons.local_fire_department_outlined,
                              label: "Calories",
                              value: calories > 0 ? "${calories.round()} kcal" : "N/A",
                            ),
                            _buildInfoChip(
                              theme,
                              icon: Icons.restaurant_outlined,
                              label: "Meals",
                              value: "$mealCount Meals",
                            ),
                            if (dietPref != "Non-Vegetarian" || planData?['dietary_preference'] != null)
                              _buildInfoChip(
                                theme,
                                icon: Icons.eco_outlined,
                                label: "Diet",
                                value: dietPref,
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Action Button: View Plan
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => DietPlanDetailScreen(
                                    plan: plan,
                                    savedDate: savedDate,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.visibility_outlined, size: 18),
                            label: const Text(
                              "View Plan",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildInfoChip(
    ThemeData theme, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.primaryColor),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 10, color: Colors.grey[600], fontWeight: FontWeight.w500),
              ),
              Text(
                value,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// =========================================================================
// DIET PLAN DETAIL SCREEN
// =========================================================================

class DietPlanDetailScreen extends StatelessWidget {
  final Map<String, dynamic> plan;
  final String savedDate;

  const DietPlanDetailScreen({
    super.key,
    required this.plan,
    required this.savedDate,
  });

  Map<String, dynamic> _extractMeals(Map<String, dynamic>? planData) {
    if (planData == null) return {};
    if (planData['meal_plan'] is Map<String, dynamic>) {
      return planData['meal_plan'] as Map<String, dynamic>;
    }
    if (planData['Day 1'] is Map<String, dynamic>) {
      return planData['Day 1'] as Map<String, dynamic>;
    }
    return planData;
  }

  double _getNutrient(Map<String, dynamic>? planData, Map<String, dynamic> meals, String field) {
    if (planData != null && planData['daily_$field'] != null) {
      return (planData['daily_$field'] as num).toDouble();
    }
    double total = 0.0;
    for (final mealKey in ['breakfast', 'morning_snack', 'lunch', 'evening_snack', 'dinner']) {
      final items = meals[mealKey];
      if (items is List) {
        for (final item in items) {
          if (item is Map && item[field] != null) {
            total += (item[field] as num).toDouble();
          }
        }
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final planData = plan['plan_data'] is Map<String, dynamic>
        ? plan['plan_data'] as Map<String, dynamic>
        : null;
    final meals = _extractMeals(planData);

    final calories = _getNutrient(planData, meals, 'calories');
    final protein = _getNutrient(planData, meals, 'protein');
    final carbs = _getNutrient(planData, meals, 'carbohydrates');
    final fat = _getNutrient(planData, meals, 'fat');
    final water = planData != null && planData['daily_water'] != null
        ? (planData['daily_water'] as num).toDouble()
        : null;

    final goal = planData?['goal']?.toString().replaceAll('_', ' ');
    final conditions = planData?['disease_conditions'];
    final conditionStr = (conditions is List && conditions.isNotEmpty)
        ? conditions.join(', ')
        : (conditions is String ? conditions : null);
    final dietPref = planData?['dietary_preference']?.toString().replaceAll('_', ' ');

    return Scaffold(
      appBar: AppBar(
        title: Text(plan['name'] ?? "Diet Plan Details"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: theme.primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.auto_awesome, color: theme.primaryColor, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plan['name'] ?? "AI Diet Plan",
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Saved on $savedDate",
                                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 12),

                    // Metadata Chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (goal != null)
                          _buildDetailBadge(
                            Icons.flag,
                            "Goal: $goal",
                            Colors.blue,
                          ),
                        if (conditionStr != null && conditionStr.isNotEmpty)
                          _buildDetailBadge(
                            Icons.health_and_safety,
                            "Condition: $conditionStr",
                            Colors.orange,
                          ),
                        if (dietPref != null && dietPref != "NONE")
                          _buildDetailBadge(
                            Icons.eco,
                            "Diet: $dietPref",
                            Colors.green,
                          ),
                        if (planData?['bmi_category'] != null)
                          _buildDetailBadge(
                            Icons.speed,
                            "BMI: ${planData!['bmi_category']}",
                            Colors.purple,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Macro Nutrition Summary
            Text(
              "Nutritional Summary",
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMacroCard(
                    theme,
                    title: "Calories",
                    value: calories > 0 ? "${calories.round()}" : "-",
                    unit: "kcal",
                    icon: Icons.local_fire_department,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMacroCard(
                    theme,
                    title: "Protein",
                    value: protein > 0 ? "${protein.round()}" : "-",
                    unit: "g",
                    icon: Icons.fitness_center,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMacroCard(
                    theme,
                    title: "Carbs",
                    value: carbs > 0 ? "${carbs.round()}" : "-",
                    unit: "g",
                    icon: Icons.grain,
                    color: Colors.amber,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMacroCard(
                    theme,
                    title: "Fat",
                    value: fat > 0 ? "${fat.round()}" : "-",
                    unit: "g",
                    icon: Icons.opacity,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
            if (water != null && water > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.water_drop, color: Colors.blue, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      "Target Hydration: ${water.toStringAsFixed(1)} Liters / day",
                      style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.blue),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Meal Breakdown
            Text(
              "Daily Meal Plan",
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            _buildMealSection(
              theme,
              title: "Breakfast",
              icon: Icons.wb_sunny_outlined,
              foods: meals['breakfast'],
            ),
            const SizedBox(height: 12),
            _buildMealSection(
              theme,
              title: "Morning Snack",
              icon: Icons.apple_outlined,
              foods: meals['morning_snack'],
            ),
            const SizedBox(height: 12),
            _buildMealSection(
              theme,
              title: "Lunch",
              icon: Icons.lunch_dining_outlined,
              foods: meals['lunch'],
            ),
            const SizedBox(height: 12),
            _buildMealSection(
              theme,
              title: "Evening Snack",
              icon: Icons.coffee_outlined,
              foods: meals['evening_snack'],
            ),
            const SizedBox(height: 12),
            _buildMealSection(
              theme,
              title: "Dinner",
              icon: Icons.dinner_dining_outlined,
              foods: meals['dinner'],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMacroCard(
    ThemeData theme, {
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              unit,
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(fontSize: 11, color: Colors.grey[700], fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMealSection(
    ThemeData theme, {
    required String title,
    required IconData icon,
    required dynamic foods,
  }) {
    final foodList = foods is List ? foods : [];

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.primaryColor, size: 22),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                Text(
                  "${foodList.length} ${foodList.length == 1 ? 'item' : 'items'}",
                  style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                ),
              ],
            ),
            if (foodList.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 8),
              ...foodList.map((item) {
                final food = item is Map ? item : {'name': item.toString()};
                final name = food['name'] ?? 'Unknown Item';
                final servingSize = food['serving_size']?.toString();
                final cal = food['calories'];
                final prot = food['protein'];
                final carbs = food['carbohydrates'];
                final fat = food['fat'];

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: theme.primaryColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                            ),
                            if (servingSize != null && servingSize.isNotEmpty)
                              Text(
                                "Serving: $servingSize",
                                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                              ),
                          ],
                        ),
                      ),
                      if (cal != null) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              "${(cal as num).round()} kcal",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            if (prot != null || carbs != null || fat != null)
                              Text(
                                "P:${prot != null ? (prot as num).round() : 0}g C:${carbs != null ? (carbs as num).round() : 0}g F:${fat != null ? (fat as num).round() : 0}g",
                                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ] else ...[
              const SizedBox(height: 8),
              Text(
                "No foods specified for this meal.",
                style: TextStyle(color: Colors.grey[500], fontSize: 13, fontStyle: FontStyle.italic),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
