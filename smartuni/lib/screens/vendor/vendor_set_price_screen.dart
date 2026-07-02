import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/qr_service.dart';

class VendorSetPriceScreen extends StatefulWidget {
  const VendorSetPriceScreen({super.key});

  @override
  State<VendorSetPriceScreen> createState() => _VendorSetPriceScreenState();
}

class _VendorSetPriceScreenState extends State<VendorSetPriceScreen> {
  final TextEditingController _amountController = TextEditingController();
  bool _loading = false;
  String? _qrContent;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _generateQr() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid amount to generate the QR.')),
      );
      return;
    }

    setState(() {
      _loading = true;
      _qrContent = null;
    });

    try {
      final response = await QrService.generateQR();
      final generated = response['qr'] ?? response['qrCode'] ?? response['data'] ?? response['code'];
      if (generated != null && generated.toString().isNotEmpty) {
        setState(() => _qrContent = generated.toString());
      } else {
        final vendorData = {
          'vendorId': 'vendor_001',
          'vendorName': 'SmartUni Vendor',
          'presetAmount': amount,
        };
        setState(() => _qrContent = vendorData.toString());
      }
    } catch (_) {
      final vendorData = {
        'vendorId': 'vendor_001',
        'vendorName': 'SmartUni Vendor',
        'presetAmount': amount,
      };
      setState(() => _qrContent = vendorData.toString());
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
        title: const Text('Set price'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Enter amount to charge', style: AppTextStyles.heading),
              const SizedBox(height: 16),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '\$',
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _generateQr,
                  child: _loading
                      ? const CircularProgressIndicator(color: AppColors.onPrimary)
                      : Text('Generate QR', style: AppTextStyles.button),
                ),
              ),
              const SizedBox(height: 28),
              if (_qrContent != null)
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Center(
                          child: QrImageView(
                            data: _qrContent!,
                            version: QrVersions.auto,
                            size: 240.0,
                            gapless: false,
                            foregroundColor: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text('Share this QR with the customer to complete the payment.', style: AppTextStyles.body, textAlign: TextAlign.center),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
