import 'dart:async';

import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/auth_service.dart';
import '../../services/api_client.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 3), _handleStartup);
  }

  Future<void> _handleStartup() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;

    if (!loggedIn) {
      Navigator.pushReplacementNamed(context, AppConstants.onboarding);
      return;
    }

    try {
      // Validate stored token (web keeps old tokens in localStorage after expiry).
      await AuthService.getProfile();
    } on UnauthorizedException {
      // ApiClient already cleared session and opened login.
      return;
    } catch (_) {
      // Backend unreachable — keep cached session and continue.
    }

    final role = await AuthService.getUserRole();
    final route = role.toLowerCase() == 'staff'
        ? AppConstants.staffDashboard
        : role.toLowerCase() == 'vendor'
            ? AppConstants.vendorDashboard
            : role.toLowerCase() == 'admin'
                ? AppConstants.adminDashboard
                : AppConstants.studentDashboard;

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, route);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'images/app background pattern 1.png',
              fit: BoxFit.cover,
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.surface.withOpacity(0.92),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.textPrimary.withOpacity(0.12),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: ClipOval(
                    child: Image.asset(
                      'images/lcu logo.jpeg',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  AppConstants.appName,
                  style: AppTextStyles.heading.copyWith(
                    color: AppColors.onPrimary,
                    fontSize: 32,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your campus life in one smart app',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.onPrimary.withOpacity(0.84),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
