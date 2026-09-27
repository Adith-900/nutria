import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../providers/ai_diet_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_modal.dart';
import '../services/api_service.dart';

class AIDietPlannerScreen extends StatefulWidget {
  const AIDietPlannerScreen({super.key});

  @override
  State<AIDietPlannerScreen> createState() => _AIDietPlannerScreenState();
}

class _AIDietPlannerScreenState extends State<AIDietPlannerScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  // Personal Information
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  String _gender = "MALE";
  String _activityLevel = "MODERATELY_ACTIVE";

  // Health Information
  List<String> _selectedDiseases = [];
  String _dietPreference = "NONE";
  String _goal = "MAINTENANCE";

  // Animation
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  bool _showResults = false;

  final List<Map<String, String>> _activityLevels = [
    {"value": "SEDENTARY", "label": "Sedentary"},
    {"value": "LIGHTLY_ACTIVE", "label": "Lightly Active"},
    {"value": "MODERATELY_ACTIVE", "label": "Moderately Active"},
    {"value": "VERY_ACTIVE", "label": "Very Active"},
    {"value": "SUPER_ACTIVE", "label": "Athlete"},
  ];

  final List<String> _diseaseOptions = [
    "Diabetes",
    "Hypertension",
    "Kidney Disease",
    "Heart Disease",
    "Thyroid Disorders",
    "PCOS",
    "Anemia",
    "Obesity",
    "Fatty Liver",
    "Arthritis",
  ];

  final List<Map<String, String>> _dietOptions = [
    {"value": "NONE", "label": "Non-Vegetarian"},
    {"value": "VEGETARIAN", "label": "Vegetarian"},
    {"value": "VEGAN", "label": "Vegan"},
    {"value": "GLUTEN_FREE", "label": "Gluten-Free"},
  ];

  final List<Map<String, String>> _goalOptions = [
    {"value": "WEIGHT_LOSS", "label": "Weight Loss"},
    {"value": "WEIGHT_GAIN", "label": "Weight Gain"},
    {"value": "MAINTENANCE", "label": "Weight Maintenance"},
    {"value": "DISEASE_MANAGEMENT", "label": "Disease Management"},
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );

    // Fetch all clinical diseases from ML model & pre-fill profile
    Future.microtask(() {
      if (!mounted) return;
      Provider.of<AIDietProvider>(context, listen: false).fetchClinicalDiseases();

      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.isAuthenticated && auth.userProfile != null) {
        final profile = auth.userProfile!;
        setState(() {
          if (profile['age'] != null) {
            _ageController.text = profile['age'].toString();
          }
          if (profile['height'] != null) {
            _heightController.text = profile['height'].toString();
          }
          if (profile['weight'] != null) {
            _weightController.text = profile['weight'].toString();
          }
          if (profile['gender'] != null) {
            final rawGender = profile['gender'].toString().toUpperCase();
            if (rawGender == "MALE" || rawGender == "FEMALE") {
              _gender = rawGender;
            }
          }
          if (profile['activity_level'] != null) {
            final rawActivity = profile['activity_level'].toString().toUpperCase();
            if (_activityLevels.any((a) => a['value'] == rawActivity)) {
              _activityLevel = rawActivity;
            }
          }
          if (profile['dietary_preference'] != null) {
            final pref = profile['dietary_preference'].toString().toUpperCase();
            if (_dietOptions.any((d) => d['value'] == pref)) {
              _dietPreference = pref;
            }
          }
          if (profile['disease_conditions'] != null) {
            final conditions = profile['disease_conditions'];
            if (conditions is List) {
              _selectedDiseases = conditions
                  .map((e) => e?.toString() ?? '')
                  .where((s) => s.isNotEmpty)
                  .toList();
            } else if (conditions is String && conditions.isNotEmpty) {
              try {
                final decoded = jsonDecode(conditions);
                if (decoded is List) {
                  _selectedDiseases = decoded
                      .map((e) => e?.toString() ?? '')
                      .where((s) => s.isNotEmpty)
                      .toList();
                }
              } catch (_) {
                _selectedDiseases = [conditions];
              }
            }
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _scrollController.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _generatePlan() async {
    if (!_formKey.currentState!.validate()) return;

    final age = int.tryParse(_ageController.text) ?? 0;
    final height = double.tryParse(_heightController.text) ?? 0;
    final weight = double.tryParse(_weightController.text) ?? 0;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final dietProvider = Provider.of<AIDietProvider>(context, listen: false);

    bool success;
    if (auth.isAuthenticated) {
      success = await dietProvider.generateAuthPlan(
        age: age,
        gender: _gender,
        height: height,
        weight: weight,
        activityLevel: _activityLevel,
        diseaseConditions: _selectedDiseases,
        dietaryPreference: _dietPreference == "NON_VEGETARIAN" ? "NONE" : _dietPreference,
        goal: _goal == "WEIGHT_MAINTENANCE" ? "MAINTENANCE" : _goal,
      );
    } else {
      success = await dietProvider.generateGuestPlan(
        age: age,
        gender: _gender,
        height: height,
        weight: weight,
        activityLevel: _activityLevel,
        diseaseConditions: _selectedDiseases,
        dietaryPreference: _dietPreference == "NON_VEGETARIAN" ? "NONE" : _dietPreference,
        goal: _goal == "WEIGHT_MAINTENANCE" ? "MAINTENANCE" : _goal,
      );
    }

    if (success && mounted) {
      setState(() {
        _showResults = true;
      });
      _animController.forward(from: 0.0);
      // Scroll to results
      await Future.delayed(const Duration(milliseconds: 200));
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(dietProvider.errorMessage ?? "Failed to generate plan"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _savePlan() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated) {
      showAuthRequiredDialog(context);
      return;
    }

    final dietProvider = Provider.of<AIDietProvider>(context, listen: false);
    if (dietProvider.isSaving || dietProvider.isCurrentPlanSaved) {
      return;
    }

    final success = await dietProvider.saveCurrentPlan(
      goal: _goal == "WEIGHT_MAINTENANCE" ? "MAINTENANCE" : _goal,
      diseaseConditions: _selectedDiseases,
      dietaryPreference: _dietPreference == "NON_VEGETARIAN" ? "NONE" : _dietPreference,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Plan saved successfully"),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(dietProvider.errorMessage ?? "Unable to save plan. Please try again."),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _downloadPDF() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated) {
      showAuthRequiredDialog(context);
      return;
    }

    final pdfUrl = "${ApiService.baseUrl}/reports/pdf";
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Export PDF Report"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Your personalized nutrition PDF report is ready."),
            const SizedBox(height: 12),
            SelectableText(
              pdfUrl,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dietProvider = Provider.of<AIDietProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("AI Diet Planner"),
        actions: [
          if (_showResults)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: "New Plan",
              onPressed: () {
                setState(() {
                  _showResults = false;
                });
                dietProvider.clearPlan();
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            _buildHeaderBanner(theme),
            const SizedBox(height: 20),

            // Input Form
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildPersonalInfoCard(theme),
                  const SizedBox(height: 16),
                  _buildHealthInfoCard(theme),
                  const SizedBox(height: 24),
                  _buildGenerateButton(theme, dietProvider),
                ],
              ),
            ),

            // Results
            if (_showResults && dietProvider.generatedPlan != null) ...[
              const SizedBox(height: 32),
              FadeTransition(
                opacity: _fadeAnimation,
                child: _buildResultsSection(theme, dietProvider.generatedPlan!),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // HEADER BANNER
  // ==========================================
  Widget _buildHeaderBanner(ThemeData theme) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D9488), Color(0xFF0284C7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.auto_awesome, size: 32, color: Colors.white),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "AI-Powered Diet Plans",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Enter your health profile to generate a personalized meal plan tailored to your conditions and goals.",
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // PERSONAL INFORMATION CARD
  // ==========================================
  Widget _buildPersonalInfoCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.person, color: theme.primaryColor, size: 22),
                const SizedBox(width: 8),
                Text("Personal Information",
                    style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 6),
            Text("Required fields to calculate your nutritional profile",
                style: theme.textTheme.bodyMedium),
            const SizedBox(height: 20),

            // Gender
            const Text("Gender",
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildChoiceChipCustom("Male", _gender == "MALE",
                    () => setState(() => _gender = "MALE"), theme),
                const SizedBox(width: 8),
                _buildChoiceChipCustom("Female", _gender == "FEMALE",
                    () => setState(() => _gender = "FEMALE"), theme),
              ],
            ),
            const SizedBox(height: 16),

            // Age, Height, Weight
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Age",
                      suffixText: "yrs",
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) return "Required";
                      final age = int.tryParse(val);
                      if (age == null || age < 1 || age > 120) return "Invalid";
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _heightController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Height",
                      suffixText: "cm",
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) return "Required";
                      final h = double.tryParse(val);
                      if (h == null || h < 50 || h > 300) return "Invalid";
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _weightController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Weight",
                      suffixText: "kg",
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) return "Required";
                      final w = double.tryParse(val);
                      if (w == null || w < 10 || w > 500) return "Invalid";
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Activity Level
            DropdownButtonFormField<String>(
              key: ValueKey(_activityLevel),
              initialValue: _activityLevels.any((a) => a['value'] == _activityLevel)
                  ? _activityLevel
                  : _activityLevels.first['value'],
              decoration: const InputDecoration(
                labelText: "Activity Level",
                prefixIcon: Icon(Icons.directions_run),
              ),
              items: _activityLevels
                  .map((lvl) => DropdownMenuItem(
                        value: lvl['value'],
                        child: Text(lvl['label']!),
                      ))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _activityLevel = val);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // HEALTH INFORMATION CARD
  // ==========================================
  Widget _buildHealthInfoCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.medical_information, color: theme.primaryColor, size: 22),
                const SizedBox(width: 8),
                Text("Health Information",
                    style: theme.textTheme.titleMedium),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text("Optional",
                      style: TextStyle(fontSize: 11, color: Colors.grey)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              "Help us personalize your plan with medical conditions and preferences",
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),

            // Disease Conditions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Disease Condition",
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                Consumer<AIDietProvider>(
                  builder: (context, dietProvider, _) {
                    final count = dietProvider.clinicalDiseases.length;
                    return TextButton.icon(
                      onPressed: () => _showDiseasePickerDialog(context, dietProvider),
                      icon: const Icon(Icons.search, size: 15),
                      label: Text(
                        count > 0 ? "Browse $count Conditions" : "Browse All Conditions",
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        visualDensity: VisualDensity.compact,
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Active selected disease tags with remove icon
            if (_selectedDiseases.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selectedDiseases.map((disease) {
                  return Chip(
                    label: Text(
                      disease,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    backgroundColor: theme.primaryColor,
                    deleteIcon: const Icon(Icons.close, size: 14, color: Colors.white),
                    onDeleted: () {
                      setState(() {
                        _selectedDiseases.remove(disease);
                      });
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
            ],

            // Common quick-select chips (only unselected ones)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _diseaseOptions
                  .where((d) => !_selectedDiseases.contains(d))
                  .map((disease) {
                return ActionChip(
                  avatar: const Icon(Icons.add, size: 14),
                  label: Text(disease, style: const TextStyle(fontSize: 12)),
                  onPressed: () {
                    setState(() {
                      _selectedDiseases.add(disease);
                    });
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Diet Preference
            const Text("Diet Preference",
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _dietOptions.map((opt) {
                final isSelected = _dietPreference == opt['value'];
                return ChoiceChip(
                  label: Text(
                    opt['label']!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected ? Colors.white : null,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() => _dietPreference = opt['value']!);
                  },
                  selectedColor: theme.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Goal
            const Text("Goal",
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _goalOptions.map((opt) {
                final isSelected = _goal == opt['value'];
                return ChoiceChip(
                  label: Text(
                    opt['label']!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected ? Colors.white : null,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() => _goal = opt['value']!);
                  },
                  selectedColor: const Color(0xFF0284C7),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // GENERATE BUTTON
  // ==========================================
  Widget _buildGenerateButton(ThemeData theme, AIDietProvider dietProvider) {
    if (dietProvider.isLoading) {
      return Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0D9488), Color(0xFF0284C7)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: SpinKitThreeBounce(color: Colors.white, size: 24),
        ),
      );
    }

    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D9488), Color(0xFF0284C7)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D9488).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _generatePlan,
          child: const Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.auto_awesome, color: Colors.white, size: 22),
                SizedBox(width: 10),
                Text(
                  "Generate AI Diet Plan",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // RESULTS SECTION
  // ==========================================
  Widget _buildResultsSection(ThemeData theme, Map<String, dynamic> plan) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Divider with label
        Row(
          children: [
            Expanded(child: Divider(color: theme.primaryColor.withValues(alpha: 0.3))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Text(
                "YOUR AI DIET PLAN",
                style: TextStyle(
                  color: theme.primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            Expanded(child: Divider(color: theme.primaryColor.withValues(alpha: 0.3))),
          ],
        ),
        const SizedBox(height: 20),

        // Health Summary
        _buildHealthSummary(theme, plan),
        const SizedBox(height: 20),

        // AI Clinical Diet Breakdown (From 12,000 Dataset ML Model)
        if (plan['clinical_diet'] != null) ...[
          _buildClinicalDietCard(theme, plan['clinical_diet']),
          const SizedBox(height: 20),
        ],

        // Meal Plan
        _buildMealPlanSection(theme, plan),
        const SizedBox(height: 20),

        // Recommended Foods
        _buildRecommendedFoods(theme, plan),
        const SizedBox(height: 20),

        // Foods to Avoid
        _buildFoodsToAvoid(theme, plan),
        const SizedBox(height: 20),

        // Nutrition Tips
        _buildNutritionTips(theme, plan),
        const SizedBox(height: 20),

        // Action Buttons
        _buildActionButtons(theme),
        const SizedBox(height: 30),
      ],
    );
  }

  // ==========================================
  // HEALTH SUMMARY CARD
  // ==========================================
  Widget _buildHealthSummary(ThemeData theme, Map<String, dynamic> plan) {
    final bmi = plan['bmi']?.toDouble() ?? 0.0;
    final bmiCategory = plan['bmi_category'] ?? 'Unknown';
    final dailyCals = plan['daily_calories']?.toDouble() ?? 0.0;
    final dailyProtein = plan['daily_protein']?.toDouble() ?? 0.0;
    final dailyWater = plan['daily_water']?.toDouble() ?? 0.0;

    Color bmiColor;
    switch (bmiCategory) {
      case 'Underweight':
        bmiColor = Colors.orange;
        break;
      case 'Normal':
        bmiColor = const Color(0xFF10B981);
        break;
      case 'Overweight':
        bmiColor = Colors.orange;
        break;
      case 'Obese':
        bmiColor = Colors.red;
        break;
      default:
        bmiColor = Colors.grey;
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Header gradient
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.primaryColor.withValues(alpha: 0.08),
                  const Color(0xFF0284C7).withValues(alpha: 0.08),
                ],
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.analytics, color: theme.primaryColor, size: 24),
                const SizedBox(width: 10),
                Text("Health Summary",
                    style: theme.textTheme.titleMedium),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // BMI Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: bmiColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: bmiColor.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "BMI: ${bmi.toStringAsFixed(1)}",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: bmiColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: bmiColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          bmiCategory,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Metrics Row
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricTile(
                        icon: Icons.local_fire_department,
                        color: Colors.orange,
                        label: "Daily Calories",
                        value: "${dailyCals.toInt()} kcal",
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricTile(
                        icon: Icons.fitness_center,
                        color: const Color(0xFF10B981),
                        label: "Protein Goal",
                        value: "${dailyProtein.toInt()}g",
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricTile(
                        icon: Icons.water_drop,
                        color: Colors.blue,
                        label: "Water Intake",
                        value: "${dailyWater.toStringAsFixed(1)}L",
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MEAL PLAN SECTION
  // ==========================================
  Widget _buildMealPlanSection(ThemeData theme, Map<String, dynamic> plan) {
    final mealPlan = plan['meal_plan'] as Map<String, dynamic>? ?? {};

    final List<Map<String, dynamic>> meals = [
      {"key": "breakfast", "label": "Breakfast", "icon": Icons.free_breakfast, "color": const Color(0xFFEAB308)},
      {"key": "morning_snack", "label": "Morning Snack", "icon": Icons.cookie, "color": Colors.orange},
      {"key": "lunch", "label": "Lunch", "icon": Icons.lunch_dining, "color": const Color(0xFF10B981)},
      {"key": "evening_snack", "label": "Evening Snack", "icon": Icons.local_cafe, "color": const Color(0xFF8B5CF6)},
      {"key": "dinner", "label": "Dinner", "icon": Icons.dinner_dining, "color": const Color(0xFF0284C7)},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.restaurant_menu, color: theme.primaryColor, size: 22),
            const SizedBox(width: 8),
            Text("Personalized Meal Plan",
                style: theme.textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 12),
        ...meals.map((meal) {
          final foods = (mealPlan[meal['key']] as List?) ?? [];
          double totalCals = 0;
          for (var f in foods) {
            totalCals += (f['calories'] as num?)?.toDouble() ?? 0;
          }

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ExpansionTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (meal['color'] as Color).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(meal['icon'] as IconData,
                    color: meal['color'] as Color, size: 22),
              ),
              title: Text(
                meal['label'] as String,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                "${foods.length} items • ${totalCals.toInt()} kcal",
                style: const TextStyle(fontSize: 12),
              ),
              children: foods.isEmpty
                  ? [
                      const ListTile(
                        title: Text("No foods assigned for this meal"),
                      )
                    ]
                  : foods.map<Widget>((f) {
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              (meal['color'] as Color).withValues(alpha: 0.1),
                          child: Icon(Icons.restaurant,
                              color: meal['color'] as Color, size: 18),
                        ),
                        title: Text(f['name'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w500)),
                        subtitle: Text(
                          "P: ${f['protein']}g  C: ${f['carbohydrates']}g  F: ${f['fat']}g  •  ${f['serving_size']}",
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: Text(
                          "${(f['calories'] as num?)?.toInt() ?? 0} kcal",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: meal['color'] as Color,
                          ),
                        ),
                      );
                    }).toList(),
            ),
          );
        }),
      ],
    );
  }

  // ==========================================
  // RECOMMENDED FOODS
  // ==========================================
  Widget _buildRecommendedFoods(ThemeData theme, Map<String, dynamic> plan) {
    final foods = (plan['recommended_foods'] as List?) ?? [];
    if (foods.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.thumb_up, color: Color(0xFF10B981), size: 22),
            const SizedBox(width: 8),
            Text("Recommended Foods", style: theme.textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: foods.length,
            itemBuilder: (context, index) {
              final f = foods[index];
              return Container(
                width: 180,
                margin: const EdgeInsets.only(right: 12),
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: const Color(0xFF10B981).withValues(alpha: 0.2),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.eco,
                                  color: Color(0xFF10B981), size: 18),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                f['name'] ?? '',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "${(f['calories'] as num?)?.toInt() ?? 0} kcal • ${f['serving_size']}",
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                        const Spacer(),
                        Text(
                          "P: ${f['protein']}g  C: ${f['carbohydrates']}g  F: ${f['fat']}g",
                          style: const TextStyle(fontSize: 10, color: Colors.grey),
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
  }

  // ==========================================
  // FOODS TO AVOID
  // ==========================================
  Widget _buildFoodsToAvoid(ThemeData theme, Map<String, dynamic> plan) {
    final foods = (plan['foods_to_avoid'] as List?) ?? [];
    if (foods.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.do_not_disturb, color: Colors.red, size: 22),
            const SizedBox(width: 8),
            Text("Foods to Avoid", style: theme.textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 140,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: foods.length,
            itemBuilder: (context, index) {
              final f = foods[index];
              return Container(
                width: 170,
                margin: const EdgeInsets.only(right: 12),
                child: Card(
                  color: Colors.red.withValues(alpha: 0.03),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.red.withValues(alpha: 0.2)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.block,
                                  color: Colors.red, size: 16),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                f['name'] ?? '',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "${(f['calories'] as num?)?.toInt() ?? 0} kcal • ${f['category']}",
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                        const Spacer(),
                        Text(
                          "Na: ${f['sodium']}mg  K: ${f['potassium']}mg",
                          style: TextStyle(
                              fontSize: 10, color: Colors.red[300]),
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
  }

  // ==========================================
  // NUTRITION TIPS
  // ==========================================
  Widget _buildNutritionTips(ThemeData theme, Map<String, dynamic> plan) {
    final tips = (plan['nutrition_tips'] as List?) ?? [];
    if (tips.isEmpty) return const SizedBox.shrink();

    // Map icon string names to Material Icons
    IconData tipIcon(String iconName) {
      switch (iconName) {
        case 'water_drop':
          return Icons.water_drop;
        case 'no_food':
          return Icons.no_food;
        case 'schedule':
          return Icons.schedule;
        case 'salt':
          return Icons.grain;
        case 'warning':
          return Icons.warning_amber;
        case 'favorite':
          return Icons.favorite;
        case 'restaurant':
          return Icons.restaurant;
        case 'grain':
          return Icons.grain;
        case 'iron':
          return Icons.hardware;
        case 'fitness_center':
          return Icons.fitness_center;
        case 'local_bar':
          return Icons.local_bar;
        case 'healing':
          return Icons.healing;
        case 'trending_down':
          return Icons.trending_down;
        case 'trending_up':
          return Icons.trending_up;
        case 'monitor_weight':
          return Icons.monitor_weight;
        case 'restaurant_menu':
          return Icons.restaurant_menu;
        case 'eco':
          return Icons.eco;
        default:
          return Icons.tips_and_updates;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.tips_and_updates, color: theme.primaryColor, size: 22),
            const SizedBox(width: 8),
            Text("Nutrition Tips", style: theme.textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 12),
        ...tips.map((tip) {
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.withValues(alpha: 0.12)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      tipIcon(tip['icon'] ?? ''),
                      color: theme.primaryColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tip['title'] ?? '',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tip['description'] ?? '',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ==========================================
  // CLINICAL DIET RECOMMENDATION CARD (ML MODEL)
  // ==========================================
  Widget _buildClinicalDietCard(ThemeData theme, Map<String, dynamic> clinicalDiet) {
    final diseaseName = clinicalDiet['disease'] ?? 'Medical Condition';
    final profile = clinicalDiet['matched_profile'] as Map<String, dynamic>? ?? {};
    final gender = profile['gender'] ?? 'Any';
    final category = profile['category'] ?? 'Adult';
    final stage = profile['disease_stage'] ?? 'Early';

    List<String> parseList(dynamic raw) {
      if (raw is List) {
        return raw.map((e) => e?.toString() ?? '').where((s) => s.isNotEmpty).toList();
      }
      return <String>[];
    }

    final eatFruits = parseList(clinicalDiet['eat_fruits']);
    final eatProteins = parseList(clinicalDiet['eat_proteins']);
    final eatGrains = parseList(clinicalDiet['eat_grains']);

    final lightFruits = parseList(clinicalDiet['light_fruits']);
    final lightVeg = parseList(clinicalDiet['light_vegetables']);
    final lightOther = parseList(clinicalDiet['light_other_foods']);

    final avoidFruits = parseList(clinicalDiet['avoid_fruits']);
    final avoidVeg = parseList(clinicalDiet['avoid_vegetables']);
    final avoidOther = parseList(clinicalDiet['avoid_other_foods']);

    final allEat = [...eatFruits, ...eatProteins, ...eatGrains];
    final allLight = [...lightFruits, ...lightVeg, ...lightOther];
    final allAvoid = [...avoidFruits, ...avoidVeg, ...avoidOther];

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.primaryColor.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Clinical AI badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0D9488), Color(0xFF0284C7)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.psychology, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Clinical Dietary Guidelines: $diseaseName",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        "AI Nearest-Neighbor Case • $gender ($category) • Stage: $stage",
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // 1. Recommended Foods
            if (allEat.isNotEmpty) ...[
              _buildClinicalCategorySection(
                title: "Recommended Foods (High Priority)",
                icon: Icons.check_circle_outline,
                color: const Color(0xFF10B981),
                fruits: eatFruits,
                proteins: eatProteins,
                grains: eatGrains,
              ),
              const SizedBox(height: 14),
            ],

            // 2. Moderation Foods (Light)
            if (allLight.isNotEmpty) ...[
              _buildClinicalCategorySection(
                title: "Consume in Moderation (Light Portion)",
                icon: Icons.info_outline,
                color: const Color(0xFFF59E0B),
                fruits: lightFruits,
                vegetables: lightVeg,
                other: lightOther,
              ),
              const SizedBox(height: 14),
            ],

            // 3. Avoid Foods
            if (allAvoid.isNotEmpty) ...[
              _buildClinicalCategorySection(
                title: "Foods to Avoid (Clinically Restricted)",
                icon: Icons.cancel_outlined,
                color: const Color(0xFFEF4444),
                fruits: avoidFruits,
                vegetables: avoidVeg,
                other: avoidOther,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildClinicalCategorySection({
    required String title,
    required IconData icon,
    required Color color,
    List<String>? fruits,
    List<String>? proteins,
    List<String>? grains,
    List<String>? vegetables,
    List<String>? other,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (fruits != null && fruits.isNotEmpty)
            _buildFoodGroupChips("Fruits", fruits, color),
          if (proteins != null && proteins.isNotEmpty)
            _buildFoodGroupChips("Proteins", proteins, color),
          if (grains != null && grains.isNotEmpty)
            _buildFoodGroupChips("Grains", grains, color),
          if (vegetables != null && vegetables.isNotEmpty)
            _buildFoodGroupChips("Vegetables", vegetables, color),
          if (other != null && other.isNotEmpty)
            _buildFoodGroupChips("Other Items", other, color),
        ],
      ),
    );
  }

  Widget _buildFoodGroupChips(String label, List<String> items, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 78,
            child: Text(
              "$label:",
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: items.map((item) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: color.withValues(alpha: 0.2)),
                  ),
                  child: Text(
                    item,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: color.withValues(alpha: 0.95),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // DISEASE PICKER MODAL (120+ ML CONDITIONS)
  // ==========================================
  void _showDiseasePickerDialog(BuildContext context, AIDietProvider dietProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        String searchQuery = "";
        return StatefulBuilder(
          builder: (context, setModalState) {
            final allDiseases = dietProvider.clinicalDiseases.isNotEmpty
                ? dietProvider.clinicalDiseases
                : _diseaseOptions;
            final filtered = allDiseases
                .where((d) => d.toLowerCase().contains(searchQuery.toLowerCase()))
                .toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.75,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              expand: false,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "Clinical Conditions Directory (${allDiseases.length})",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Select conditions to apply clinical dietary rules from our 12,000-case ML model",
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        decoration: InputDecoration(
                          hintText: "Search conditions (e.g. Diabetes, Asthma, GERD...)",
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                          filled: true,
                          fillColor: Colors.grey.withValues(alpha: 0.08),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onChanged: (q) {
                          setModalState(() => searchQuery = q);
                        },
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(
                                child: Text("No conditions matching search."),
                              )
                            : ListView.separated(
                                controller: scrollController,
                                itemCount: filtered.length,
                                separatorBuilder: (_, __) => const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final d = filtered[index];
                                  final isSel = _selectedDiseases.contains(d);
                                  return ListTile(
                                    dense: true,
                                    title: Text(
                                      d,
                                      style: TextStyle(
                                        fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                                        color: isSel ? Theme.of(context).primaryColor : null,
                                      ),
                                    ),
                                    trailing: isSel
                                        ? Icon(Icons.check_circle, color: Theme.of(context).primaryColor)
                                        : const Icon(Icons.add_circle_outline, color: Colors.grey),
                                    onTap: () {
                                      setState(() {
                                        if (isSel) {
                                          _selectedDiseases.remove(d);
                                        } else {
                                          _selectedDiseases.add(d);
                                        }
                                      });
                                      setModalState(() {});
                                    },
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text("Done (${_selectedDiseases.length} selected)"),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // ==========================================
  // ACTION BUTTONS
  // ==========================================
  Widget _buildActionButtons(ThemeData theme) {
    final dietProvider = Provider.of<AIDietProvider>(context);
    final isSaving = dietProvider.isSaving;
    final isSaved = dietProvider.isCurrentPlanSaved;
    final isBusy = dietProvider.isLoading || isSaving;

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: (isBusy || isSaved) ? null : _savePlan,
            icon: isSaving
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.primaryColor,
                    ),
                  )
                : Icon(
                    isSaved ? Icons.check_circle : Icons.save,
                    color: isSaved ? Colors.green : theme.primaryColor,
                  ),
            label: Text(
              isSaving
                  ? "Saving..."
                  : isSaved
                      ? "Saved"
                      : "Save Plan",
              style: TextStyle(
                color: isSaved ? Colors.green : null,
                fontWeight: isSaved ? FontWeight.bold : null,
              ),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: BorderSide(
                color: isSaved ? Colors.green : theme.primaryColor,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isBusy ? null : _downloadPDF,
            icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
            label: const Text("PDF Report"),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: Colors.red),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: isBusy ? null : _generatePlan,
            icon: const Icon(Icons.refresh),
            label: const Text("Regenerate"),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // HELPER: Custom ChoiceChip
  // ==========================================
  Widget _buildChoiceChipCustom(
      String label, bool isSelected, VoidCallback onTap, ThemeData theme) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? theme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected
                ? theme.primaryColor
                : Colors.grey.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : null,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}


