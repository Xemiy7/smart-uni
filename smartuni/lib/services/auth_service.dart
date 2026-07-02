import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import 'api_client.dart';

class AuthService {
  AuthService._();

  static const String _roleKey = 'user_role';
  static const String _userIdKey = 'user_id';
  static const String _subRoleKey = 'user_sub_role';

  static Future<Map<String, dynamic>> register(
    Map<String, dynamic> data,
  ) async {
    final role = data['role']?.toString() ?? 'student';
    final String endpoint;
    if (role == 'vendor') {
      endpoint = '/auth/vendor';
    } else if (role == 'staff') {
      endpoint = '/auth/staff';
    } else {
      endpoint = '/auth/student';
    }

    final body = {
      'username': data['name'] ?? data['username'] ?? '',
      'email': data['email'] ?? '',
      'password': data['password'] ?? '',
      'pin': '0000',
      'department': data['department'] ?? '',
      'faculty': data['faculty'] ?? '',
      'gender': data['gender'] ?? '',
      'date_of_birth': data['date_of_birth'] ?? '',
      'contact_info': data['contact_info'] ?? '',
      'profile_image': data['profile_image'] ?? '',
    };

    if (role == 'student') {
      body['matric_no'] = data['matricNumber'] ?? data['matric_no'] ?? '';
      body['level'] = data['level'] ?? '100';
      body['faculty'] = data['faculty'] ?? '';
      body['department'] = data['department'] ?? '';
    } else if (role == 'vendor') {
      body['business_name'] = data['business_name'] ?? '';
      final withdrawalPin =
          data['withdrawal_pin']?.toString() ?? data['pin']?.toString() ?? '';
      if (withdrawalPin.length == 4) {
        body['pin'] = withdrawalPin;
      }
    } else if (role == 'staff') {
      body['sub_role'] =
          data['sub_role'] ?? data['staff_role'] ?? 'university_admin';
      if (data['departments'] != null) {
        body['departments'] = data['departments'];
      }
    }

    final response = await ApiClient.post(endpoint, body);
    final result = Map<String, dynamic>.from(response as Map);

    if (result.containsKey('token')) {
      final savedRole = result['role']?.toString() ?? role;
      await saveUserData(
        result['token'].toString(),
        savedRole,
        result['userId']?.toString() ?? result['id']?.toString() ?? '',
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_subRoleKey, result['sub_role']?.toString() ?? '');
    }

    return result;
  }

  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final response = await ApiClient.post('/auth/login', {
      'email': email,
      'password': password,
    });

    if (response is Map<String, dynamic> && response.containsKey('token')) {
      await saveUserData(
        response['token'].toString(),
        response['role']?.toString() ?? '',
        response['userId']?.toString() ?? response['id']?.toString() ?? '',
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('username', response['username']?.toString() ?? '');
      await prefs.setString(
        _subRoleKey,
        response['sub_role']?.toString() ?? '',
      );
    }

    return Map<String, dynamic>.from(response as Map);
  }

  static Future<Map<String, dynamic>> verifyPin(String pin) async {
    final response = await ApiClient.post('/auth/verify-pin', {'pin': pin});
    return Map<String, dynamic>.from(response as Map);
  }

  static Future<Map<String, dynamic>> getProfile() async {
    final response = await ApiClient.get('/auth/profile');
    final profile = Map<String, dynamic>.from(response as Map);

    // Parse departments if it's a JSON string (from MySQL JSON field)
    if (profile['departments'] is String) {
      try {
        profile['departments'] = jsonDecode(profile['departments'] as String);
      } catch (e) {
        profile['departments'] = [];
      }
    }

    final subRole = profile['sub_role']?.toString() ?? '';
    if (subRole.isNotEmpty) {
      await saveSubRole(subRole);
    }

    return profile;
  }

  static Future<void> saveSubRole(String subRole) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_subRoleKey, subRole);
  }

  static Future<Map<String, dynamic>> updateStudentDetails({
    required String matricNo,
    required String faculty,
    required String department,
    required String level,
  }) async {
    final response = await ApiClient.put('/auth/profile/student-details', {
      'matric_no': matricNo,
      'faculty': faculty,
      'department': department,
      'level': level,
    });
    return Map<String, dynamic>.from(response as Map);
  }

  static Future<Map<String, dynamic>> updateProfileImage(
    String imageUrl,
  ) async {
    final response = await ApiClient.put('/auth/profile/image', {
      'profile_image': imageUrl,
    });
    return Map<String, dynamic>.from(response as Map);
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String username,
    String? contactInfo,
    String? gender,
    String? dateOfBirth,
  }) async {
    final response = await ApiClient.put('/auth/profile/update', {
      'username': username,
      'contact_info': contactInfo ?? '',
      'gender': gender,
      'date_of_birth': dateOfBirth,
    });
    return Map<String, dynamic>.from(response as Map);
  }

  static Future<Map<String, dynamic>> updateQuote(String quote) async {
    final response = await ApiClient.put('/auth/profile/quote', {
      'bio_quote': quote,
    });
    return Map<String, dynamic>.from(response as Map);
  }

  static Future<Map<String, dynamic>> changePassword({
    String? currentPassword,
    String? pin,
    required String newPassword,
  }) async {
    final body = <String, dynamic>{'new_password': newPassword};
    if (currentPassword != null && currentPassword.isNotEmpty) {
      body['current_password'] = currentPassword;
    }
    if (pin != null && pin.isNotEmpty) {
      body['pin'] = pin;
    }
    final response = await ApiClient.put('/auth/change-password', body);
    return Map<String, dynamic>.from(response as Map);
  }

  static Future<Map<String, dynamic>> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    final response = await ApiClient.put('/auth/change-pin', {
      'current_pin': currentPin,
      'new_pin': newPin,
    });
    return Map<String, dynamic>.from(response as Map);
  }

  static Future<void> clearSession() async {
    await ApiClient.clearSession();
  }

  static Future<void> logout() async {
    await clearSession();
    ApiClient.navigatorKey.currentState?.pushNamedAndRemoveUntil(
      AppConstants.login,
      (route) => false,
    );
  }

  static Future<bool> isLoggedIn() async {
    final token = await ApiClient.getToken();
    return token != null && token.isNotEmpty;
  }

  static Future<String> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_roleKey) ?? '';
  }

  static Future<String> getSubRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_subRoleKey) ?? '';
  }

  static Future<String> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey) ?? '';
  }

  static Future<void> saveUserData(
    String token,
    String role,
    String userId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString(_roleKey, role);
    await prefs.setString(_userIdKey, userId);
  }
}
