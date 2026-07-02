import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_text_styles.dart';
import '../../services/wallet_service.dart';

class FeedingPinScreen extends StatefulWidget {
  final String vendorId;
  final String restaurantName;
  final double amount;

  const FeedingPinScreen({
    super.key,
    this.vendorId = '',
    this.restaurantName = 'Restaurant',
    this.amount = 0,
  });

  @override
  State<FeedingPinScreen> createState() => _FeedingPinScreenState();
}

class _FeedingPinScreenState extends State<FeedingPinScreen> {
  String _pin = '';
  bool _loading = false;

  String get _vendorId => widget.vendorId;
  String get _vendorName => widget.restaurantName;
  double get _amount => widget.amount;

  Future<void> _confirmPin() async {
    if (_pin.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your 4-digit feeding PIN')),
      );
      return;
    }

    if (_vendorId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Restaurant not selected. Go back and choose again.'),
        ),
      );
      return;
    }

    if (_amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid payment amount.')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final result = await WalletService.createFeedingSession(
        _vendorId,
        _amount,
        _pin,
      );
      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        AppConstants.studentFeedingQr,
        arguments: {
          'vendorName': _vendorName,
          'amount': _amount,
          'sessionId': result['session_id']?.toString() ?? '',
          'qrPayload': result['qr_payload']?.toString() ?? '',
          'referenceNo': result['reference_no']?.toString() ?? '',
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _buildPinKey(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: Text(label, style: AppTextStyles.heading.copyWith(fontSize: 22)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Confirm PIN'),
        backgroundColor: AppColors.primary,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pay $_vendorName', style: AppTextStyles.subheading),
              const SizedBox(height: 8),
              Text(
                'Amount: ₦${_amount.toStringAsFixed(2)}',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Enter your 4-digit feeding PIN',
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  4,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: index < _pin.length
                          ? AppColors.primary
                          : AppColors.border,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  ...List.generate(9, (index) {
                    final label = '${index + 1}';
                    return _buildPinKey(label, () {
                      if (_pin.length < 4) setState(() => _pin += label);
                    });
                  }),
                  const SizedBox(width: 72, height: 72),
                  _buildPinKey('0', () {
                    if (_pin.length < 4) setState(() => _pin += '0');
                  }),
                  _buildPinKey('<', () {
                    if (_pin.isNotEmpty) {
                      setState(() => _pin = _pin.substring(0, _pin.length - 1));
                    }
                  }),
                ],
              ),
              const Spacer(),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _loading || _pin.length != 4 ? null : _confirmPin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Generate Payment QR'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
