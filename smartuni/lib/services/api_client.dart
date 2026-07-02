import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../constants/app_constants.dart';

class ApiClient {
  ApiClient._();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  static final http.Client _client = http.Client();
  static const String _tokenKey = 'auth_token';
  static String get baseUrl => ApiConfig.baseUrl;

  static Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  static Future<String?> getToken() async {
    final prefs = await _prefs;
    return prefs.getString(_tokenKey);
  }

  static Future<void> saveToken(String token) async {
    final prefs = await _prefs;
    await prefs.setString(_tokenKey, token);
  }

  static Future<void> clearToken() async {
    await clearSession();
  }

  /// Clears all persisted auth/session keys (web localStorage included).
  static Future<void> clearSession() async {
    final prefs = await _prefs;
    await prefs.remove(_tokenKey);
    await prefs.remove('user_role');
    await prefs.remove('user_id');
    await prefs.remove('user_sub_role');
    await prefs.remove('username');
    await prefs.remove('cached_profile');
  }

  static void _redirectToLogin() {
    navigatorKey.currentState?.pushNamedAndRemoveUntil(
      AppConstants.login,
      (route) => false,
    );
  }

  static bool _isInvalidTokenBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['error'] != null) {
        final error = decoded['error'].toString().toLowerCase();
        return error.contains('invalid or expired token') ||
            error.contains('expired token') ||
            error.contains('invalid token');
      }
    } catch (_) {}
    return false;
  }

  static Future<void> _handleAuthFailure() async {
    await clearSession();
    _redirectToLogin();
  }

  static Future<Map<String, String>> _buildHeaders() async {
    final token = await getToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  static Future<dynamic> get(String path) async {
    final headers = await _buildHeaders();
    final response = await _client.get(Uri.parse('$baseUrl$path'), headers: headers);
    return await _handleResponse(response);
  }

  static Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final headers = await _buildHeaders();
    final response = await _client.post(
      Uri.parse('$baseUrl$path'),
      headers: headers,
      body: jsonEncode(body),
    );
    return await _handleResponse(response);
  }

  static Future<dynamic> put(String path, Map<String, dynamic> body) async {
    final headers = await _buildHeaders();
    final response = await _client.put(
      Uri.parse('$baseUrl$path'),
      headers: headers,
      body: jsonEncode(body),
    );
    return await _handleResponse(response);
  }

  static Future<dynamic> delete(String path) async {
    final headers = await _buildHeaders();
    final response = await _client.delete(Uri.parse('$baseUrl$path'), headers: headers);
    return await _handleResponse(response);
  }

  static Future<dynamic> _handleResponse(http.Response response) async {
    if (response.statusCode == 401 ||
        (response.statusCode == 403 && _isInvalidTokenBody(response.body))) {
      await _handleAuthFailure();
      throw UnauthorizedException('Session expired. Please log in again.');
    }

    if (response.statusCode >= 400) {
      throw ApiException(response.statusCode, response.body);
    }

    if (response.body.isEmpty) {
      return <String, dynamic>{};
    }

    try {
      return jsonDecode(response.body);
    } catch (exception) {
      throw ApiException(response.statusCode, 'Unable to decode response: ${exception.toString()}');
    }
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException(this.statusCode, this.message);

  String get displayMessage {
    try {
      final decoded = jsonDecode(message);
      if (decoded is Map && decoded['error'] != null) {
        return decoded['error'].toString();
      }
    } catch (_) {
      // Not JSON — use raw message below.
    }
    return message;
  }

  @override
  String toString() => displayMessage;
}

class UnauthorizedException implements Exception {
  final String message;

  UnauthorizedException(this.message);

  @override
  String toString() => 'UnauthorizedException: $message';
}
