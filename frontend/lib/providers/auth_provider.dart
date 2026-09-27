import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
// lib/providers/auth_provider.dart
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  Map<String, dynamic>? _userProfile;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isAuthenticated = false;

  Map<String, dynamic>? get userProfile => _userProfile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _isAuthenticated;
  bool get isAdmin => _userProfile != null ? (_userProfile!['is_admin'] == true) : false;

  AuthProvider() {
    checkToken();
  }

  // Clear errors
  void clearErrors() {
    _errorMessage = null;
    notifyListeners();
  }

  // Check login token status on startup
  Future<void> checkToken() async {
    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      if (token != null) {
        _isAuthenticated = true;
        await fetchProfile();
      } else {
        _isAuthenticated = false;
      }
    } catch (e) {
      _isAuthenticated = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Register
  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String? gender,
    DateTime? dob,
    double? height,
    double? weight,
    String? activityLevel,
    String? dietPref,
    List<String>? conditions,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final dobStr = dob != null ? DateFormat('yyyy-MM-dd').format(dob) : null;
      
      final body = {
        'email': email,
        'password': password,
        'full_name': fullName,
        'phone_number': phone,
        'gender': gender,
        'date_of_birth': dobStr,
        'height': height,
        'weight': weight,
        'activity_level': activityLevel,
        'dietary_preference': dietPref,
        'disease_conditions': conditions ?? [],
      };

      final response = await ApiService.post('/auth/register', body);
      final data = jsonDecode(response.body);
      
      await ApiService.saveToken(data['access_token']);
      _isAuthenticated = true;
      await fetchProfile();
      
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

  // Login
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final body = {
        'email': email,
        'password': password,
      };

      final response = await ApiService.post('/auth/login', body);
      final data = jsonDecode(response.body);

      await ApiService.saveToken(data['access_token']);
      _isAuthenticated = true;
      await fetchProfile();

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

  Future<void> fetchProfile() async {
    try {
      final response = await ApiService.get('/users/profile');
      _userProfile = jsonDecode(response.body);
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      final err = e.toString();
      if (err.contains("401") || err.contains("Unauthorized")) {
        _isAuthenticated = false;
        _userProfile = null;
        await ApiService.clearToken();
      } else {
        _errorMessage = err.replaceFirst('Exception: ', '');
      }
      notifyListeners();
    }
  }

  // Update Profile
  Future<bool> updateProfile(Map<String, dynamic> updatedFields) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiService.put('/users/update-profile', updatedFields);
      _userProfile = jsonDecode(response.body);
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

  // Logout
  Future<void> logout() async {
    await ApiService.clearToken();
    _userProfile = null;
    _isAuthenticated = false;
    notifyListeners();
  }
}
