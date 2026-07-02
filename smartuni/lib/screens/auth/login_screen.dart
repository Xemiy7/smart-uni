import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _loading = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _loading = true);
    try {
      if (!_emailController.text.trim().contains('@')) {
        throw Exception('Please enter a valid email address.');
      }
      final response = await AuthService.login(
        _emailController.text.trim(),
        _passwordController.text,
      );

      final token = response['token']?.toString();
      final role = response['role']?.toString() ?? await AuthService.getUserRole();
      final userId = response['userId']?.toString() ?? '';
      if (token != null && token.isNotEmpty) {
        await AuthService.saveUserData(token, role, userId);
      }

      if (!mounted) return;
      if (role.toLowerCase() == 'staff') {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppConstants.staffDashboard,
          (route) => false,
        );
      } else if (role.toLowerCase() == 'admin') {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppConstants.adminDashboard,
          (route) => false,
        );
      } else if (role.toLowerCase() == 'vendor') {
        Navigator.pushNamedAndRemoveUntil(context, AppConstants.vendorDashboard, (route) => false);
      } else {
        Navigator.pushNamedAndRemoveUntil(context, AppConstants.studentDashboard, (route) => false);
      }
        } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.center,
                child: Image.asset(
                  'images/lcu logo.jpeg',
                  width: 96,
                  height: 96,
                ),
              ),
              const SizedBox(height: 20),
              Text('Welcome back', style: AppTextStyles.heading),
              const SizedBox(height: 12),
              Text('Log in to your SmartUni account to continue.', style: AppTextStyles.body),
              const SizedBox(height: 30),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email address',
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _passwordController,
                obscureText: _hidePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _hidePassword ? Icons.visibility : Icons.visibility_off,
                      color: AppColors.icon,
                    ),
                    onPressed: () => setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _login,
                  child: _loading
                      ? const CircularProgressIndicator(color: AppColors.onPrimary)
                      : Text('Log In', style: AppTextStyles.button),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Forgot password flow is not available yet.')),
                    );
                  },
                  child: Text('Forgot password?', style: AppTextStyles.body.copyWith(color: AppColors.primary)),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Don’t have an account?', style: AppTextStyles.body),
                  TextButton(
                    onPressed: () => Navigator.pushReplacementNamed(context, AppConstants.signup),
                    child: const Text('Sign Up'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
