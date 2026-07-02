import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';

class PaymentAmountScreen extends StatefulWidget {
  final Map<String, dynamic> arguments;

  const PaymentAmountScreen({super.key, required this.arguments});

  @override
  State<PaymentAmountScreen> createState() => _PaymentAmountScreenState();
}

class _PaymentAmountScreenState extends State<PaymentAmountScreen> {
  String _amount = '';

  String get vendorName =>
      widget.arguments['restaurantName']?.toString() ?? 'Restaurant';
  String get vendorId =>
      widget.arguments['vendorId']?.toString() ??
      widget.arguments['vendor_id']?.toString() ??
      widget.arguments['id']?.toString() ??
      '';

  double get _amountValue => double.tryParse(_amount) ?? 0.0;

  void _addDigit(String value) {
    if (value == '.' && _amount.contains('.')) return;
    if (_amount.length >= 12) return;
    setState(() => _amount = '$_amount$value');
  }

  void _removeDigit() {
    if (_amount.isEmpty) return;
    setState(() => _amount = _amount.substring(0, _amount.length - 1));
  }

  void _continueToPin() {
    if (_amountValue <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an amount before continuing.')),
      );
      return;
    }

    if (vendorId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not identify this restaurant. Go back and try again.'),
        ),
      );
      return;
    }

    Navigator.pushNamed(
      context,
      AppConstants.studentFeedingPin,
      arguments: {
        'vendorId': vendorId,
        'restaurantName': vendorName,
        'amount': _amountValue,
      },
    );
  }

  Widget _buildKey(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(label, style: AppTextStyles.heading.copyWith(fontSize: 24)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(vendorName),
        backgroundColor: AppColors.primary,
      ),
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('images/app background pattern 1.png'),
              fit: BoxFit.cover,
              opacity: 0.08,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                Text(
                  'Enter amount to pay',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 28,
                    horizontal: 24,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '₦${_amount.isEmpty ? '0.00' : _amount}',
                        style: AppTextStyles.heading.copyWith(fontSize: 42),
                      ),
                      const SizedBox(height: 8),
                      Text('Amount', style: AppTextStyles.body),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        alignment: WrapAlignment.center,
                        children: [
                          ...List.generate(9, (index) {
                            final label = '${index + 1}';
                            return _buildKey(label, () => _addDigit(label));
                          }),
                          _buildKey('.', () => _addDigit('.')),
                          _buildKey('0', () => _addDigit('0')),
                          _buildKey('<', _removeDigit),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    onPressed: _amountValue > 0 ? _continueToPin : null,
                    child: const Text('CONTINUE'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
