import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_text_styles.dart';
import '../../services/wallet_service.dart';

class FeedingQrScreen extends StatefulWidget {
  final String vendorName;
  final double amount;
  final String sessionId;
  final String qrPayload;
  final String referenceNo;

  const FeedingQrScreen({
    super.key,
    this.vendorName = 'Restaurant',
    this.amount = 0,
    this.sessionId = '',
    this.qrPayload = '',
    this.referenceNo = '',
  });

  @override
  State<FeedingQrScreen> createState() => _FeedingQrScreenState();
}

class _FeedingQrScreenState extends State<FeedingQrScreen> {
  String _status = 'pending';
  String _referenceNo = '';
  Timer? _pollTimer;

  String get _vendorName => widget.vendorName;
  double get _amount => widget.amount;
  String get _sessionId => widget.sessionId;
  String get _qrPayload => widget.qrPayload;

  bool get _hasQr => _qrPayload.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _referenceNo = widget.referenceNo;
    _startPolling();
  }

  void _startPolling() {
    if (_sessionId.isEmpty) return;
    _pollTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _checkStatus(),
    );
  }

  Future<void> _checkStatus() async {
    try {
      final session = await WalletService.getFeedingSession(_sessionId);
      final status = session['status']?.toString() ?? 'pending';
      final reference = session['reference_no']?.toString() ?? '';
      if (!mounted) return;
      setState(() {
        if (status != _status) _status = status;
        if (reference.isNotEmpty) _referenceNo = reference;
      });
      if (status == 'completed') {
        _pollTimer?.cancel();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _returnToFeeding() {
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppConstants.studentFeeding,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final completed = _status == 'completed';
    final expired = _status == 'expired';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Payment QR Code'),
        backgroundColor: AppColors.primary,
        automaticallyImplyLeading: !completed,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_hasQr) ...[
                const Icon(Icons.error_outline, color: AppColors.error, size: 72),
                const SizedBox(height: 16),
                Text(
                  'Could not generate QR code',
                  style: AppTextStyles.heading.copyWith(fontSize: 24),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Check that your phone and computer are on the same Wi‑Fi, '
                  'then try the payment again.',
                  style: AppTextStyles.body,
                  textAlign: TextAlign.center,
                ),
              ] else if (completed) ...[
                const Icon(Icons.check_circle, color: Colors.green, size: 72),
                const SizedBox(height: 16),
                Text(
                  'Payment Complete',
                  style: AppTextStyles.heading.copyWith(fontSize: 24),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Text('Receipt', style: AppTextStyles.subheading),
                      const SizedBox(height: 12),
                      Text(
                        '₦${_amount.toStringAsFixed(2)}',
                        style: AppTextStyles.heading.copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Restaurant: $_vendorName',
                        style: AppTextStyles.body,
                        textAlign: TextAlign.center,
                      ),
                      if (_referenceNo.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Reference: $_referenceNo',
                          style: AppTextStyles.body.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        'Thank you for your payment',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
              ] else if (expired) ...[
                const Icon(Icons.error_outline, color: AppColors.error, size: 72),
                const SizedBox(height: 16),
                Text(
                  'QR Code Expired',
                  style: AppTextStyles.heading.copyWith(fontSize: 24),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Please start the payment again from the feeding page.',
                  style: AppTextStyles.body,
                  textAlign: TextAlign.center,
                ),
              ] else ...[
                Text(
                  'Show this code to $_vendorName',
                  style: AppTextStyles.subheading,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Amount: ₦${_amount.toStringAsFixed(2)}',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Center(
                    child: QrImageView(
                      data: _qrPayload,
                      version: QrVersions.auto,
                      size: 240,
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Waiting for restaurant to scan...',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Center(child: CircularProgressIndicator()),
              ],
              const Spacer(),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed:
                      !_hasQr || completed || expired ? _returnToFeeding : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  child: Text(
                    !_hasQr
                        ? 'Go back'
                        : completed
                            ? 'Done'
                            : 'Waiting for scan...',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
