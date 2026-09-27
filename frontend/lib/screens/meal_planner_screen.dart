import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../providers/diet_provider.dart';
import '../services/api_service.dart';

class MealPlannerScreen extends StatefulWidget {
  const MealPlannerScreen({super.key});

  @override
  State<MealPlannerScreen> createState() => _MealPlannerScreenState();
}

class _MealPlannerScreenState extends State<MealPlannerScreen> {
  String _selectedType = "DAILY"; // DAILY, WEEKLY, MONTHLY
  String _activeDayTab = "Day 1"; // tab selector for multi-day plans

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final diet = Provider.of<DietProvider>(context, listen: false);
      diet.fetchSavedMealPlans();
    });
  }

  void _generate() async {
    final dietProvider = Provider.of<DietProvider>(context, listen: false);
    final success = await dietProvider.generatePlanSchedule(_selectedType);
    
    if (success && mounted) {
      setState(() {
        _activeDayTab = "Day 1";
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("New meal plan generated successfully!"),
          backgroundColor: Colors.green,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(dietProvider.errorMessage ?? "Generation failed"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _saveActivePlan() async {
    final dietProvider = Provider.of<DietProvider>(context, listen: false);
    if (dietProvider.activeMealPlan == null) return;
    
    final success = await dietProvider.saveMealPlan(dietProvider.activeMealPlan!);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Meal plan saved to history!"),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dietProvider = Provider.of<DietProvider>(context);
    final theme = Theme.of(context);
    final plan = dietProvider.activeMealPlan;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Diet Planner"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Plan Generator Controls
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Generate Diet Schedule", style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    const Text("Generate a customized food plan matching your calorie goals and disease constraints."),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedType,
                            decoration: const InputDecoration(labelText: "Duration Schedule"),
                            items: const [
                              DropdownMenuItem(value: "DAILY", child: Text("Daily Plan")),
                              DropdownMenuItem(value: "WEEKLY", child: Text("7-Day Weekly")),
                              DropdownMenuItem(value: "MONTHLY", child: Text("30-Day Rotating")),
                            ],
                            onChanged: (val) {
                              setState(() {
                                _selectedType = val!;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        dietProvider.isLoading
                            ? const SpinKitThreeBounce(color: Color(0xFF0D9488), size: 30)
                            : ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(120, 50),
                                ),
                                onPressed: _generate,
                                child: const Text("Generate"),
                              ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Active Plan Display Panel
            if (plan != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      plan['name'] ?? "Current Diet Plan",
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.save, color: Colors.green),
                        tooltip: "Save Plan",
                        onPressed: _saveActivePlan,
                      ),
                      IconButton(
                        icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
                        tooltip: "Download PDF Report",
                        onPressed: () {
                          // Provide PDF URL Link
                          final pdfUrl = "${ApiService.baseUrl}/reports/pdf?plan_id=${plan['id']}";
                          _showDownloadPrompt(pdfUrl);
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Day tabs scroll indicator (for Weekly/Monthly plans)
              if (plan['plan_data'] != null && (plan['plan_data'] as Map).keys.length > 1)
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: (plan['plan_data'] as Map).keys.map((dayKey) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text(dayKey),
                          selected: _activeDayTab == dayKey,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _activeDayTab = dayKey.toString();
                              });
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              const SizedBox(height: 12),

              // Selected day meal plan detail items
              if (plan['plan_data'] != null && (plan['plan_data'] as Map)[_activeDayTab] != null)
                _buildMealDayView((plan['plan_data'] as Map)[_activeDayTab], theme),
            ] else
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Column(
                    children: [
                      Icon(Icons.restaurant_menu, size: 50, color: Colors.grey),
                      SizedBox(height: 10),
                      Text("No plan generated yet. Select schedule above!"),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 24),
            
            // Saved Plans History List
            Text("Diet History & Saved Schedules", style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            if (dietProvider.savedMealPlans.isEmpty)
              const Text("No saved plans found in your history log.")
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: dietProvider.savedMealPlans.length,
                itemBuilder: (context, index) {
                  final savedPlan = dietProvider.savedMealPlans[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const Icon(Icons.event_note, color: Color(0xFF0D9488)),
                      title: Text(savedPlan['name']),
                      subtitle: Text(
                        "Type: ${savedPlan['type']} | Range: ${savedPlan['start_date']} to ${savedPlan['end_date']}",
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.visibility),
                            onPressed: () {
                              setState(() {
                                dietProvider.generatePlanSchedule(savedPlan['type']); // reload mock
                              });
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.download, color: Colors.red),
                            onPressed: () {
                              final pdfUrl = "${ApiService.baseUrl}/reports/pdf?plan_id=${savedPlan['id']}";
                              _showDownloadPrompt(pdfUrl);
                            },
                          )
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  // Visualizing the meal timings
  Widget _buildMealDayView(Map<String, dynamic> dayMeals, ThemeData theme) {
    final List<String> mealKeys = ["breakfast", "morning_snack", "lunch", "evening_snack", "dinner"];
    final Map<String, String> displayNames = {
      "breakfast": "Breakfast",
      "morning_snack": "Morning Snack",
      "lunch": "Lunch",
      "evening_snack": "Evening Snack",
      "dinner": "Dinner"
    };

    return Column(
      children: mealKeys.map((key) {
        final foods = dayMeals[key] as List? ?? [];
        double calsTot = 0.0;
        
        for (var f in foods) {
          calsTot += double.tryParse(f['calories'].toString()) ?? 0.0;
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ExpansionTile(
            leading: Icon(
              key.contains('snack') ? Icons.cookie : Icons.restaurant,
              color: theme.primaryColor,
            ),
            title: Text(
              displayNames[key] ?? key,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text("${foods.length} items • ${calsTot.toInt()} kcal total"),
            children: foods.map((f) {
              return ListTile(
                title: Text(f['name'], style: const TextStyle(fontWeight: FontWeight.w500)),
                subtitle: Text("Serving: ${f['serving_size']} | P: ${f['protein']}g C: ${f['carbohydrates']}g F: ${f['fat']}g"),
                trailing: Text(
                  "${double.tryParse(f['calories'].toString())?.toInt() ?? 0} kcal",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  void _showDownloadPrompt(String url) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Export PDF Report"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Your custom nutrition PDF health guidelines are ready."),
            const SizedBox(height: 12),
            SelectableText(
              url,
              style: const TextStyle(fontSize: 12, color: Colors.blue),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }
}

