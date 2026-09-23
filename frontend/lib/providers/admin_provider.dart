import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AdminProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;

  List<dynamic> _users = [];
  Map<String, dynamic> _analytics = {
    'active_users': 0,
    'most_searched_diseases': [],
    'popular_foods': [],
    'recommendation_accuracy': 0.0,
  };

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<dynamic> get users => _users;
  Map<String, dynamic> get analytics => _analytics;

  // Clear errors
  void clearErrors() {
    _errorMessage = null;
    notifyListeners();
  }

  // Fetch Users
  Future<void> fetchUsers() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await ApiService.get('/admin/users');
      _users = jsonDecode(response.body);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Toggle user account suspension
  Future<bool> toggleUserSuspension(int userId) async {
    _errorMessage = null;
    try {
      final response = await ApiService.put('/admin/users/$userId/suspend', {});
      final updatedUser = jsonDecode(response.body);
      
      // Update local cache
      final index = _users.indexWhere((u) => u['id'] == userId);
      if (index != -1) {
        _users[index] = updatedUser;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // Delete User Account
  Future<bool> deleteUser(int userId) async {
    _errorMessage = null;
    try {
      await ApiService.delete('/admin/users/$userId');
      _users.removeWhere((u) => u['id'] == userId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // Load Admin Dashboard analytics metrics
  Future<void> fetchAnalytics() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await ApiService.get('/admin/analytics');
      _analytics = jsonDecode(response.body);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Trigger recommendation model retraining
  Future<bool> retrainModel() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await ApiService.post('/admin/model/retrain', null);
      await fetchAnalytics(); // reload accuracy metrics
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

  // Upload CSV Food dataset
  Future<bool> uploadFoodDataset(List<int> bytes, String filename) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final streamedResponse = await ApiService.uploadMultipart(
        '/admin/dataset/upload', 
        'file', 
        bytes, 
        filename
      );
      
      final response = await httpResponseFromStream(streamedResponse);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['detail'] ?? "Failed to upload file.");
      }
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // Utility to convert StreamedResponse to standard Response
  Future<dynamic> httpResponseFromStream(dynamic streamedResponse) async {
    final response = await streamedResponse;
    final responseBytes = await response.stream.toBytes();
    final responseString = utf8.decode(responseBytes);
    
    // We create a mock http.Response structure compatible with parser
    // Return standard response container mapping properties
    return ResponseMock(response.statusCode, responseString);
  }
}

// Minimal mocked Response container
class ResponseMock {
  final int statusCode;
  final String body;
  ResponseMock(this.statusCode, this.body);
}
