import 'package:flutter/material.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/wallet_service.dart';

class TransactionPinScreen extends StatefulWidget {
  const TransactionPinScreen({super.key});

  @override
  State<TransactionPinScreen> createState() => _TransactionPinScreenState();
}

class _TransactionPinScreenState extends State<TransactionPinScreen> {
  final TextEditingController _pinController = TextEditingController();
  bool _loading = false;
  String _recipientId = '';
  String _recipientName = 'Vendor';
  double _amount = 0.0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map<String, dynamic>) {
        _recipientId = args['recipientId']?.toString() ?? '';
        _recipientName = args['recipientName']?.toString() ?? 'Vendor';
        _amount = (args['amount'] is num)
            ? (args['amount'] as num).toDouble()
            : double.tryParse(args['amount']?.toString() ?? '0') ?? 0.0;
      }
      _initialized = true;
    }
  }

  // PinCodeTextField disposes the controller passed to it; do not dispose again here.

  Future<void> _submitTransfer() async {
    final pin = _pinController.text.trim();
    if (pin.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid 6-digit PIN.')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final result = await WalletService.transfer(_recipientId, _amount, pin);
      final success = result['success'] == true || result['status'] == 'success';

      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction completed successfully.')),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message']?.toString() ?? 'Transfer failed.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Confirm PIN'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Paying $_recipientName', style: AppTextStyles.subheading),
              const SizedBox(height: 8),
              Text('Amount: \$${_amount.toStringAsFixed(2)}', style: AppTextStyles.body),
              const SizedBox(height: 30),
              Text('Enter your 6-digit PIN', style: AppTextStyles.caption),
              const SizedBox(height: 16),
              PinCodeTextField(
                appContext: context,
                length: 6,
                controller: _pinController,
                obscureText: true,
                keyboardType: TextInputType.number,
                animationType: AnimationType.fade,
                pinTheme: PinTheme(
                  activeColor: AppColors.primary,
                  selectedColor: AppColors.primary,
                  inactiveColor: AppColors.border,
                  fieldHeight: 50,
                  fieldWidth: 42,
                ),
                onChanged: (_) {},
              ),
              const Spacer(),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submitTransfer,
                  child: _loading
                      ? const CircularProgressIndicator(color: AppColors.onPrimary)
                      : Text('Pay now', style: AppTextStyles.button),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
