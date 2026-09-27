import 'package:flutter/material.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  // Inputs
  final _heightController = TextEditingController(text: "170");
  final _weightController = TextEditingController(text: "70");
  final _ageController = TextEditingController(text: "30");
  String _gender = "MALE";
  String _activityLevel = "MODERATELY_ACTIVE";

  // Outputs
  double? _bmi;
  String _bmiCategory = "";
  double? _dailyCalories;
  double? _dailyWater;

  final List<String> _activityLevels = [
    "SEDENTARY",
    "LIGHTLY_ACTIVE",
    "MODERATELY_ACTIVE",
    "VERY_ACTIVE",
    "SUPER_ACTIVE"
  ];

  void _calculate() {
    final h = double.tryParse(_heightController.text) ?? 170.0;
    final w = double.tryParse(_weightController.text) ?? 70.0;
    final age = int.tryParse(_ageController.text) ?? 30;

    // 1. BMI calculation
    final hM = h / 100.0;
    final bmiVal = w / (hM * hM);
    setState(() {
      _bmi = double.parse(bmiVal.toStringAsFixed(2));
      if (_bmi! < 18.5) {
        _bmiCategory = "Underweight";
      } else if (_bmi! < 25.0) {
        _bmiCategory = "Normal";
      } else if (_bmi! < 30.0) {
        _bmiCategory = "Overweight";
      } else {
        _bmiCategory = "Obese";
      }
    });

    // 2. BMR/TDEE calculation (Mifflin-St Jeor)
    double bmr = 0.0;
    if (_gender == "MALE") {
      bmr = 10.0 * w + 6.25 * h - 5.0 * age + 5.0;
    } else {
      bmr = 10.0 * w + 6.25 * h - 5.0 * age - 161.0;
    }

    double activityFactor = 1.2;
    if (_activityLevel == "SEDENTARY") activityFactor = 1.2;
    if (_activityLevel == "LIGHTLY_ACTIVE") activityFactor = 1.375;
    if (_activityLevel == "MODERATELY_ACTIVE") activityFactor = 1.55;
    if (_activityLevel == "VERY_ACTIVE") activityFactor = 1.725;
    if (_activityLevel == "SUPER_ACTIVE") activityFactor = 1.9;

    setState(() {
      _dailyCalories = bmr * activityFactor;
      // Water
      _dailyWater = w * 0.033 + (_activityLevel != "SEDENTARY" ? 0.75 : 0.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Health Calculators"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text("Physical Variables", style: theme.textTheme.titleMedium),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Text("Gender:"),
                        const SizedBox(width: 16),
                        ChoiceChip(
                          label: const Text("Male"),
                          selected: _gender == "MALE",
                          onSelected: (val) => setState(() => _gender = "MALE"),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text("Female"),
                          selected: _gender == "FEMALE",
                          onSelected: (val) => setState(() => _gender = "FEMALE"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _heightController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: "Height (cm)"),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _weightController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: "Weight (kg)"),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _ageController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: "Age (yrs)"),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _activityLevel,
                      decoration: const InputDecoration(labelText: "Activity Level"),
                      items: _activityLevels
                          .map((level) => DropdownMenuItem(
                                value: level,
                                child: Text(level.replaceAll('_', ' ')),
                              ))
                          .toList(),
                      onChanged: (val) => setState(() => _activityLevel = val!),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _calculate,
                        child: const Text("Calculate Metrics"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // Output summary
            if (_bmi != null)
              Card(
                color: theme.primaryColor.withValues(alpha: 0.05),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: theme.primaryColor.withValues(alpha: 0.2)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Text("Your Core Diagnostics Output", style: theme.textTheme.titleMedium),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildOutputCol("BMI", "${_bmi!}", _bmiCategory, Colors.blue),
                          _buildOutputCol("Daily Calories", "${_dailyCalories!.toInt()}", "kcal/day", Colors.orange),
                          _buildOutputCol("Daily Water", _dailyWater!.toStringAsFixed(2), "Liters/day", Colors.teal),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutputCol(String label, String value, String subtitle, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        Text(
          subtitle,
          style: const TextStyle(color: Colors.grey, fontSize: 11),
        ),
      ],
    );
  }
}
