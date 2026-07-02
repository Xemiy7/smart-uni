import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  String? token;
  String? userRole;
  String? userId;
  bool isLoggedIn = false;
  bool isLoading = false;

  Future<void> loadUserFromPrefs() async {
    isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString('auth_token');
    userRole = prefs.getString('user_role');
    userId = prefs.getString('user_id');
    isLoggedIn = token != null && token!.isNotEmpty;

    isLoading = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    isLoading = true;
    notifyListeners();

    await AuthService.login(email, password);
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString('auth_token');
    userRole = prefs.getString('user_role');
    userId = prefs.getString('user_id');
    isLoggedIn = token != null && token!.isNotEmpty;

    isLoading = false;
    notifyListeners();
  }

  Future<void> logout() async {
    isLoading = true;
    notifyListeners();

    await AuthService.logout();
    token = null;
    userRole = null;
    userId = null;
    isLoggedIn = false;

    isLoading = false;
    notifyListeners();
  }

  Future<void> setPin(String pin) async {
    isLoading = true;
    notifyListeners();

    await AuthService.verifyPin(pin);

    isLoading = false;
    notifyListeners();
  }
}
