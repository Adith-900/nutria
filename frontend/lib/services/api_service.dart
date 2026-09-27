import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class ApiService {
  // Configured default local addresses.
  // Physical device connected via USB: run `adb reverse tcp:8000 tcp:8000`
  // so that localhost on the device maps directly to your PC's port 8000.
  static String get baseUrl {
    if (kIsWeb) {
      return "http://localhost:8000/api";
    }
    return "http://localhost:8000/api";
  }

  static const Duration _timeout = Duration(seconds: 10);

  static Future<String?> get _token async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', token);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
  }

  static Future<Map<String, String>> _headers() async {
    final token = await _token;
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // Wraps network errors into readable messages
  static Future<http.Response> _safeRequest(Future<http.Response> Function() fn) async {
    try {
      return await fn().timeout(_timeout);
    } on TimeoutException {
      throw Exception('Connection timed out. Make sure the backend is running and run: adb reverse tcp:8000 tcp:8000');
    } on SocketException catch (e) {
      throw Exception('Cannot connect to server: ${e.message}. Ensure adb reverse tcp:8000 tcp:8000 is set up.');
    }
  }

  // GET Request
  static Future<http.Response> get(String endpoint) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await _headers();
    return _safeRequest(() => http.get(url, headers: headers))
        .then(_handleResponse);
  }

  // POST Request
  static Future<http.Response> post(String endpoint, Map<String, dynamic>? body) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await _headers();
    return _safeRequest(() => http.post(
          url,
          headers: headers,
          body: body != null ? jsonEncode(body) : null,
        )).then(_handleResponse);
  }

  // PUT Request
  static Future<http.Response> put(String endpoint, Map<String, dynamic> body) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await _headers();
    return _safeRequest(() => http.put(url, headers: headers, body: jsonEncode(body)))
        .then(_handleResponse);
  }

  // DELETE Request
  static Future<http.Response> delete(String endpoint) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await _headers();
    return _safeRequest(() => http.delete(url, headers: headers))
        .then(_handleResponse);
  }

  // File Upload (e.g. Dataset CSV or Profile Picture)
  static Future<http.StreamedResponse> uploadMultipart(
    String endpoint,
    String fieldName,
    List<int> bytes,
    String filename,
  ) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final request = http.MultipartRequest('POST', url);

    final token = await _token;
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(http.MultipartFile.fromBytes(
      fieldName,
      bytes,
      filename: filename,
    ));

    return await request.send();
  }

  // Response validator
  static http.Response _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    } else if (response.statusCode == 401) {
      throw Exception("Unauthorized: Token expired or invalid.");
    } else {
      try {
        final body = jsonDecode(response.body);
        if (body is Map && body.containsKey('detail')) {
          final detail = body['detail'];
          if (detail is List) {
            final msg = detail.map((e) => e is Map ? (e['msg'] ?? e.toString()) : e.toString()).join(', ');
            throw Exception(msg);
          }
          throw Exception(detail.toString());
        }
      } on FormatException {
        // Response is plain text or HTML, not JSON
      }
      final errorMsg = response.body.isNotEmpty 
          ? response.body.trim() 
          : "An error occurred with code ${response.statusCode}";
      throw Exception(errorMsg);
    }
  }
}

