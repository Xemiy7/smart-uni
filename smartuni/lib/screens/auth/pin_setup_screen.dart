import 'package:flutter/material.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/auth_service.dart';

class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();
  bool _loading = false;
  bool _pinCreated = false;

  // PinCodeTextField disposes controllers passed to it; do not dispose again here.

  Future<void> _goToLogin() async {
    await AuthService.clearSession();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppConstants.login, (route) => false);
  }

  Future<void> _submitPin() async {
    final pin = _pinController.text.trim();
    final confirmPin = _confirmPinController.text.trim();

    if (pin.length != 4 || confirmPin.length != 4) {
      _showMessage('Please enter a 4-digit PIN in both fields.');
      return;
    }

    if (pin != confirmPin) {
      _showMessage('PINs do not match. Please try again.');
      return;
    }

    setState(() => _loading = true);

    try {
      final response = await AuthService.verifyPin(pin);
      if (!mounted) return;

      final success = response['success'] == true ||
          response['message']?.toString().toLowerCase().contains('success') == true;

      if (!success) {
        _showMessage(response['message']?.toString() ?? response['error']?.toString() ?? 'PIN setup failed.');
        return;
      }

      setState(() => _pinCreated = true);
      _showMessage('PIN created successfully. Sign in to continue.');
      await _goToLogin();
    } catch (error) {
      if (!mounted) return;
      _showMessage(error.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Set PIN'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Create a secure 4-digit feeding PIN', style: AppTextStyles.heading),
              const SizedBox(height: 14),
              Text(
                'Use this PIN to verify campus feeding payments. After setup you will sign in with your email and password.',
                style: AppTextStyles.body,
              ),
              if (_pinCreated) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'PIN created successfully.',
                          style: AppTextStyles.body.copyWith(color: Colors.green.shade800),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 32),
              Text('Enter PIN', style: AppTextStyles.subheading),
              const SizedBox(height: 12),
              PinCodeTextField(
                appContext: context,
                controller: _pinController,
                length: 4,
                obscureText: true,
                keyboardType: TextInputType.number,
                animationType: AnimationType.fade,
                enabled: !_pinCreated,
                pinTheme: PinTheme(
                  activeColor: AppColors.primary,
                  selectedColor: AppColors.primary,
                  inactiveColor: AppColors.border,
                  fieldHeight: 52,
                  fieldWidth: 44,
                ),
                onChanged: (_) {},
              ),
              const SizedBox(height: 24),
              Text('Confirm PIN', style: AppTextStyles.subheading),
              const SizedBox(height: 12),
              PinCodeTextField(
                appContext: context,
                controller: _confirmPinController,
                length: 4,
                obscureText: true,
                keyboardType: TextInputType.number,
                animationType: AnimationType.fade,
                enabled: !_pinCreated,
                pinTheme: PinTheme(
                  activeColor: AppColors.primary,
                  selectedColor: AppColors.primary,
                  inactiveColor: AppColors.border,
                  fieldHeight: 52,
                  fieldWidth: 44,
                ),
                onChanged: (_) {},
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading || _pinCreated ? null : _submitPin,
                  child: _loading
                      ? const CircularProgressIndicator(color: AppColors.onPrimary)
                      : Text('Confirm PIN', style: AppTextStyles.button),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton(
                  onPressed: _loading ? null : _goToLogin,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    foregroundColor: AppColors.primary,
                  ),
                  child: Text('Done', style: AppTextStyles.button.copyWith(color: AppColors.primary)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
