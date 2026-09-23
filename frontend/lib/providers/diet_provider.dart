import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class DietProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;

  // Disease Knowledge Base
  List<dynamic> _diseases = [];
  Map<String, dynamic>? _selectedDisease;

  // Food Knowledge Base
  List<dynamic> _foods = [];
  Map<String, dynamic>? _selectedFood;

  // Telemetry Metric Tracking
  List<dynamic> _metricLogs = [];
  double _todayWaterIntake = 0.0;
  double _todayCalorieIntake = 0.0;
  double _todayProteinIntake = 0.0;

  // Meal Plans & Recommendations
  Map<String, dynamic>? _activeRecommendations;
  List<dynamic> _savedMealPlans = [];
  Map<String, dynamic>? _activeMealPlan; // holds generated structure

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<dynamic> get diseases => _diseases;
  Map<String, dynamic>? get selectedDisease => _selectedDisease;
  List<dynamic> get foods => _foods;
  Map<String, dynamic>? get selectedFood => _selectedFood;
  List<dynamic> get metricLogs => _metricLogs;
  double get todayWaterIntake => _todayWaterIntake;
  double get todayCalorieIntake => _todayCalorieIntake;
  double get todayProteinIntake => _todayProteinIntake;
  Map<String, dynamic>? get activeRecommendations => _activeRecommendations;
  List<dynamic> get savedMealPlans => _savedMealPlans;
  Map<String, dynamic>? get activeMealPlan => _activeMealPlan;

  // Clear errors
  void clearErrors() {
    _errorMessage = null;
    notifyListeners();
  }

  // Fetch Diseases
  Future<void> fetchDiseases({String? search}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final endpoint = search != null ? '/diseases?search=$search' : '/diseases';
      final response = await ApiService.get(endpoint);
      _diseases = jsonDecode(response.body);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Disease Details
  Future<void> fetchDiseaseDetail(int id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await ApiService.get('/diseases/$id');
      _selectedDisease = jsonDecode(response.body);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Foods
  Future<void> fetchFoods({String? search, String? category}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      String query = '';
      if (search != null) query += 'search=$search&';
      if (category != null) query += 'category=$category&';
      
      final endpoint = query.isNotEmpty ? '/foods?$query' : '/foods';
      final response = await ApiService.get(endpoint);
      _foods = jsonDecode(response.body);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Food Details
  Future<void> fetchFoodDetail(int id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await ApiService.get('/foods/$id');
      _selectedFood = jsonDecode(response.body);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Logs/Metrics History
  Future<void> fetchMetricLogs() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await ApiService.get('/users/metrics');
      _metricLogs = jsonDecode(response.body);
      
      // Calculate today's values
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      _todayWaterIntake = 0.0;
      _todayCalorieIntake = 0.0;
      _todayProteinIntake = 0.0;

      for (var log in _metricLogs) {
        if (log['date'] == todayStr) {
          _todayWaterIntake = double.tryParse(log['water_intake'].toString()) ?? 0.0;
          _todayCalorieIntake = double.tryParse(log['calorie_intake'].toString()) ?? 0.0;
          _todayProteinIntake = double.tryParse(log['protein_intake'].toString()) ?? 0.0;
          break;
        }
      }
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Add telemetry metric (Water intake log, Calorie tracking, weight metrics)
  Future<bool> logTelemetry({double? weight, double? water, double? calories, double? protein}) async {
    _errorMessage = null;
    // We do NOT block screen loading for telemetry increments to support smooth micro-animations.
    try {
      final body = <String, dynamic>{};
      if (weight != null) body['weight'] = weight;
      if (water != null) body['water_intake'] = water;
      if (calories != null) body['calorie_intake'] = calories;
      if (protein != null) body['protein_intake'] = protein;

      await ApiService.post('/users/metrics', body);
      await fetchMetricLogs(); // refresh local telemetry numbers
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // Generate recommendations (Single-day plan overview)
  Future<void> generateActiveRecommendations() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await ApiService.post('/recommendations/generate', null);
      _activeRecommendations = jsonDecode(response.body);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Generate meal plans (Daily, Weekly, Monthly rotating schedules)
  Future<bool> generatePlanSchedule(String type) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await ApiService.post('/meal-plans/generate?type=$type', null);
      _activeMealPlan = jsonDecode(response.body);
      await fetchSavedMealPlans(); // reload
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

  // Fetch saved plans
  Future<void> fetchSavedMealPlans() async {
    try {
      final response = await ApiService.get('/meal-plans');
      _savedMealPlans = jsonDecode(response.body);
      notifyListeners();
    } catch (e) {
      // quiet fail
    }
  }

  // Save generated meal plan explicitly
  Future<bool> saveMealPlan(Map<String, dynamic> plan) async {
    _isLoading = true;
    notifyListeners();
    try {
      final body = {
        'name': plan['name'],
        'type': plan['type'],
        'start_date': plan['start_date'],
        'end_date': plan['end_date'],
        'plan_data': plan['plan_data'],
      };
      await ApiService.post('/meal-plans', body);
      await fetchSavedMealPlans();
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
}
