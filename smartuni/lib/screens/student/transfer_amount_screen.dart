import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/wallet_service.dart';

class TransferAmountScreen extends StatefulWidget {
  final double remainingToday;

  const TransferAmountScreen({super.key, this.remainingToday = 7000});

  @override
  State<TransferAmountScreen> createState() => _TransferAmountScreenState();
}

class _TransferAmountScreenState extends State<TransferAmountScreen> {
  String _amount = '';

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

    if (_amountValue > widget.remainingToday) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Daily limit exceeded. You can send up to ₦${widget.remainingToday.toStringAsFixed(2)} more today.',
          ),
        ),
      );
      return;
    }

    Navigator.pushNamed(
      context,
      AppConstants.studentTransferPin,
      arguments: {'amount': _amountValue},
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
        title: const Text('Send money'),
        backgroundColor: AppColors.primary,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Daily limit remaining: ₦${widget.remainingToday.toStringAsFixed(2)}',
                style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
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
                    Text('Amount to send', style: AppTextStyles.body),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: Wrap(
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
              ),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  onPressed: _amountValue > 0 ? _continueToPin : null,
                  child: const Text('CONTINUE'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
