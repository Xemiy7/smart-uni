import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_text_styles.dart';
import '../../services/wallet_service.dart';
import '../../widgets/bottom_nav_bar.dart';
import 'vendor_transaction_detail.dart';

class VendorScanBalanceScreen extends StatefulWidget {
  const VendorScanBalanceScreen({super.key});

  @override
  State<VendorScanBalanceScreen> createState() =>
      _VendorScanBalanceScreenState();
}

class _VendorScanBalanceScreenState extends State<VendorScanBalanceScreen> {
  bool _loading = true;
  double _todayEarnings = 0;
  double _walletBalance = 0;
  int _txnCount = 0;
  List<Map<String, dynamic>> _todayTransactions = [];

  @override
  void initState() {
    super.initState();
    _loadEarnings();
  }

  Future<void> _loadEarnings() async {
    setState(() => _loading = true);
    try {
      final data = await WalletService.getTodayEarnings();
      final txns = data['transactions'];
      setState(() {
        _todayEarnings =
            double.tryParse(data['today_earnings']?.toString() ?? '0') ?? 0;
        _walletBalance =
            double.tryParse(data['balance']?.toString() ?? '0') ?? 0;
        _txnCount = int.tryParse(data['transaction_count']?.toString() ?? '0') ?? 0;
        _todayTransactions = txns is List
            ? txns.whereType<Map<String, dynamic>>().toList()
            : [];
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load earnings: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openScanner() {
    Navigator.pushNamed(context, AppConstants.vendorQr).then((_) => _loadEarnings());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Earnings & Scan'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadEarnings,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's earnings",
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _loading
                        ? const CircularProgressIndicator()
                        : Text(
                            '₦${_todayEarnings.toStringAsFixed(2)}',
                            style: AppTextStyles.heading.copyWith(fontSize: 36),
                          ),
                    const SizedBox(height: 8),
                    Text(
                      '$_txnCount payment(s) today · Wallet: ₦${_walletBalance.toStringAsFixed(2)}',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 58,
                child: ElevatedButton.icon(
                  onPressed: _openScanner,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan student QR code'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Only payments where the student selected your restaurant will complete successfully.',
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              Text('Today\'s receipts', style: AppTextStyles.subheading),
              const SizedBox(height: 12),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_todayTransactions.isEmpty)
                Text(
                  'No payments received today yet.',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                )
              else
                ..._todayTransactions.map((txn) {
                  final referenceNo = txn['reference_no']?.toString() ?? '';
                  final amount =
                      double.tryParse(txn['amount']?.toString() ?? '0') ?? 0;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primary.withOpacity(0.12),
                        child: const Icon(Icons.receipt, color: AppColors.primary),
                      ),
                      title: Text(
                        referenceNo.isNotEmpty
                            ? 'Ref: $referenceNo'
                            : 'Feeding payment',
                      ),
                      subtitle: Text(
                        txn['description']?.toString() ?? 'Payment received',
                      ),
                      trailing: Text(
                        '₦${amount.toStringAsFixed(2)}',
                        style: AppTextStyles.subheading.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              VendorTransactionDetail(transaction: txn),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 1),
    );
  }
}
