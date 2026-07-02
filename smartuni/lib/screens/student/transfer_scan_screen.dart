import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/wallet_service.dart';

class TransferScanScreen extends StatefulWidget {
  const TransferScanScreen({super.key});

  @override
  State<TransferScanScreen> createState() => _TransferScanScreenState();
}

class _TransferScanScreenState extends State<TransferScanScreen> {
  bool _scanned = false;
  bool _processing = false;
  final MobileScannerController _controller = MobileScannerController();

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    if (_scanned || _processing) return;
    final value = capture.barcodes.first.rawValue;
    if (value == null || value.isEmpty) return;

    setState(() {
      _scanned = true;
      _processing = true;
    });

    try {
      final result = await WalletService.completeTransferPayment(value);
      if (!mounted) return;

      final amount = result['amount']?.toString() ?? '';
      final referenceNo = result['reference_no']?.toString() ?? '';
      final senderName = result['sender_name']?.toString() ?? 'Student';

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Column(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 64),
              const SizedBox(height: 12),
              Text(
                'Money Received',
                style: AppTextStyles.heading.copyWith(fontSize: 22),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '+₦$amount received',
                style: AppTextStyles.subheading.copyWith(color: Colors.green),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'From: $senderName',
                style: AppTextStyles.body,
                textAlign: TextAlign.center,
              ),
              if (referenceNo.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Reference: $referenceNo',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Scan Failed'),
          content: Text(e.toString()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      setState(() {
        _scanned = false;
        _processing = false;
      });
    } finally {
      if (mounted && _processing) {
        setState(() => _processing = false);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Receive money'),
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _handleBarcode,
          ),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.onPrimary.withOpacity(0.7),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          if (_processing)
            Container(
              color: Colors.black45,
              child: const Center(child: CircularProgressIndicator()),
            ),
          Positioned(
            bottom: 40,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface.withOpacity(0.92),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Scan the sender\'s transfer QR code',
                    style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Funds will be added to your wallet instantly.',
                    style: AppTextStyles.caption,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
