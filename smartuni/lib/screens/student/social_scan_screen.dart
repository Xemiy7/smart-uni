import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../services/social_service.dart';
import '../../utils/social_rank.dart';

class SocialScanScreen extends StatefulWidget {
  const SocialScanScreen({super.key});

  @override
  State<SocialScanScreen> createState() => _SocialScanScreenState();
}

class _SocialScanScreenState extends State<SocialScanScreen> {
  bool _scanned = false;
  bool _processing = false;
  final MobileScannerController _controller = MobileScannerController();

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    if (_scanned || _processing) return;
    final value = capture.barcodes.first.rawValue;
    if (value == null || value.isEmpty) return;

    final friendId = SocialService.parseFriendIdFromQr(value);
    if (friendId == null) {
      _showError('This is not a SmartUni social card QR code.');
      return;
    }

    setState(() {
      _scanned = true;
      _processing = true;
    });

    try {
      final result = await SocialService.connectWithFriend(friendId);
      if (!mounted) return;

      final count = SocialRank.parseCount(result['social_count']);
      await showGlassDialog<void>(
        context: context,
        barrierDismissible: false,
        title: Column(
          children: [
            Icon(Icons.people, color: SocialRank.colorFor(count), size: 56),
            const SizedBox(height: 12),
            Text(
              'Friend connected!',
              style: AppTextStyles.heading.copyWith(fontSize: 22),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              result['message']?.toString() ??
                  'You are now connected. Their card is saved on your device.',
              style: AppTextStyles.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Social count: $count (${SocialRank.labelFor(count)})',
              style: AppTextStyles.subheading.copyWith(
                color: SocialRank.colorFor(count),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context, true);
            },
            child: const Text('Done'),
          ),
        ],
      );
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
      setState(() {
        _scanned = false;
        _processing = false;
      });
    } finally {
      if (mounted && _processing && !_scanned) {
        setState(() => _processing = false);
      }
    }
  }

  Future<void> _showError(String message) async {
    await showGlassDialog<void>(
      context: context,
      title: const Text('Scan failed'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    );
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
        title: const Text('Scan social card'),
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
                    'Scan another student\'s social card',
                    style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You\'ll both save each other\'s cards and your social count will increase.',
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
