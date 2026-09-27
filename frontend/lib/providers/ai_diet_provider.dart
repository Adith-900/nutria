import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AIDietProvider extends ChangeNotifier {
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isCurrentPlanSaved = false;
  String? _errorMessage;

  // Generated plan result
  Map<String, dynamic>? _generatedPlan;

  // Saved plan history (authenticated users only)
  List<dynamic> _planHistory = [];
  bool _isLoadingHistory = false;
  String? _historyError;

  // Clinical diseases list from ML model
  List<String> _clinicalDiseases = [];
  bool _isLoadingDiseases = false;

  // Getters
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isCurrentPlanSaved => _isCurrentPlanSaved;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic>? get generatedPlan => _generatedPlan;
  List<dynamic> get planHistory => _planHistory;
  bool get isLoadingHistory => _isLoadingHistory;
  String? get historyError => _historyError;
  List<String> get clinicalDiseases => _clinicalDiseases;
  bool get isLoadingDiseases => _isLoadingDiseases;

  /// Fetch list of all 120 clinical diseases recognized by the ML model
  Future<void> fetchClinicalDiseases() async {
    if (_clinicalDiseases.isNotEmpty) return;
    _isLoadingDiseases = true;
    notifyListeners();
    try {
      final response = await ApiService.get('/recommendations/clinical-diseases');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['diseases'] != null) {
          _clinicalDiseases = List<String>.from(data['diseases']);
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch clinical diseases: $e');
    } finally {
      _isLoadingDiseases = false;
      notifyListeners();
    }
  }

  /// Directly query clinical diet recommendations for a disease condition
  Future<Map<String, dynamic>?> fetchClinicalDiet({
    required String disease,
    String gender = "Any",
    int? age,
    String diseaseStage = "Early",
  }) async {
    try {
      final body = {
        'disease': disease,
        'gender': gender,
        if (age != null) 'age': age,
        'disease_stage': diseaseStage,
      };
      final response = await ApiService.post('/recommendations/clinical-diet', body);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'];
      }
    } catch (e) {
      debugPrint('Error fetching clinical diet: $e');
    }
    return null;
  }

  // Clear errors
  void clearErrors() {
    _errorMessage = null;
    notifyListeners();
  }

  // Clear generated plan
  void clearPlan() {
    _generatedPlan = null;
    _isCurrentPlanSaved = false;
    notifyListeners();
  }

  /// Generate AI Diet Plan for **guest** users (no auth required).
  Future<bool> generateGuestPlan({
    required int age,
    required String gender,
    required double height,
    required double weight,
    required String activityLevel,
    List<String> diseaseConditions = const [],
    String dietaryPreference = "NONE",
    String goal = "MAINTENANCE",
  }) async {
    _isLoading = true;
    _isCurrentPlanSaved = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final body = {
        'age': age,
        'gender': gender,
        'height': height,
        'weight': weight,
        'activity_level': activityLevel,
        'disease_conditions': diseaseConditions,
        'dietary_preference': dietaryPreference,
        'goal': goal,
      };

      final response = await ApiService.post('/recommendations/guest-generate', body);
      _generatedPlan = jsonDecode(response.body);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Generate AI Diet Plan for **authenticated** users.
  Future<bool> generateAuthPlan({
    int? age,
    String? gender,
    double? height,
    double? weight,
    String? activityLevel,
    List<String>? diseaseConditions,
    String? dietaryPreference,
    String goal = "MAINTENANCE",
  }) async {
    _isLoading = true;
    _isCurrentPlanSaved = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final body = <String, dynamic>{
        'goal': goal,
      };
      if (age != null) body['age'] = age;
      if (gender != null) body['gender'] = gender;
      if (height != null) body['height'] = height;
      if (weight != null) body['weight'] = weight;
      if (activityLevel != null) body['activity_level'] = activityLevel;
      if (diseaseConditions != null) body['disease_conditions'] = diseaseConditions;
      if (dietaryPreference != null) body['dietary_preference'] = dietaryPreference;

      final response = await ApiService.post('/recommendations/generate', body);
      _generatedPlan = jsonDecode(response.body);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Save the current generated plan (authenticated users only).
  Future<bool> saveCurrentPlan({
    String? goal,
    List<String>? diseaseConditions,
    String? dietaryPreference,
  }) async {
    if (_generatedPlan == null) return false;
    if (_isSaving) return false;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      final planData = {
        'Day 1': _generatedPlan!['meal_plan'],
        'meal_plan': _generatedPlan!['meal_plan'],
        'daily_calories': _generatedPlan!['daily_calories'],
        'daily_protein': _generatedPlan!['daily_protein'],
        'daily_water': _generatedPlan!['daily_water'],
        'bmi': _generatedPlan!['bmi'],
        'bmi_category': _generatedPlan!['bmi_category'],
        if (goal != null) 'goal': goal,
        if (diseaseConditions != null) 'disease_conditions': diseaseConditions,
        if (dietaryPreference != null) 'dietary_preference': dietaryPreference,
        if (_generatedPlan!['recommended_foods'] != null)
          'recommended_foods': _generatedPlan!['recommended_foods'],
        if (_generatedPlan!['foods_to_avoid'] != null)
          'foods_to_avoid': _generatedPlan!['foods_to_avoid'],
        if (_generatedPlan!['nutrition_tips'] != null)
          'nutrition_tips': _generatedPlan!['nutrition_tips'],
      };

      final body = {
        'name': 'AI Diet Plan (${now.month}/${now.day}/${now.year})',
        'type': 'DAILY',
        'start_date': now.toIso8601String().substring(0, 10),
        'end_date': now.toIso8601String().substring(0, 10),
        'plan_data': planData,
      };

      await ApiService.post('/meal-plans', body);
      _isCurrentPlanSaved = true;
      _isSaving = false;
      notifyListeners();

      // Refresh plan history in background
      fetchPlanHistory();
      return true;
    } catch (e) {
      _isSaving = false;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Fetch saved plan history (authenticated users only).
  Future<void> fetchPlanHistory() async {
    _isLoadingHistory = true;
    _historyError = null;
    notifyListeners();

    try {
      final response = await ApiService.get('/meal-plans');
      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        _planHistory = decoded;
      } else {
        _planHistory = [];
      }
      _isLoadingHistory = false;
      notifyListeners();
    } catch (e) {
      _isLoadingHistory = false;
      _historyError = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  /// Reset history state on logout
  void clearHistory() {
    _planHistory = [];
    _historyError = null;
    _isCurrentPlanSaved = false;
    notifyListeners();
  }
}
