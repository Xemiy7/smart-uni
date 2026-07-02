import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/wallet_service.dart';
import 'vendor_transaction_detail.dart';

class VendorWalletScreen extends StatefulWidget {
  const VendorWalletScreen({super.key});

  @override
  State<VendorWalletScreen> createState() => _VendorWalletScreenState();
}

class _VendorWalletScreenState extends State<VendorWalletScreen> {
  bool _loading = true;
  double _earnings = 0.0;
  List _transactions = [];

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  Future<void> _loadWallet() async {
    setState(() => _loading = true);
    try {
      final balance = await WalletService.getBalance();
      final history = await WalletService.getTransactionHistory();
      setState(() {
        _earnings = double.tryParse(balance['balance']?.toString() ?? '0') ?? 0.0;
        _transactions = history;
      });
    } catch (_) {
      // ignore errors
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
        title: const Text('Wallet'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadWallet,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: _loading
                      ? Shimmer.fromColors(
                          baseColor: AppColors.primaryLight,
                          highlightColor: AppColors.primary,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(height: 20, width: 150, color: AppColors.primaryLight),
                              const SizedBox(height: 14),
                              Container(height: 34, width: 180, color: AppColors.primaryLight),
                            ],
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total earnings', style: AppTextStyles.body.copyWith(color: AppColors.onPrimary)),
                            const SizedBox(height: 14),
                            Text('\$${_earnings.toStringAsFixed(2)}', style: AppTextStyles.heading.copyWith(color: AppColors.onPrimary, fontSize: 36)),
                          ],
                        ),
                ),
                const SizedBox(height: 28),
                Text('Recent payments', style: AppTextStyles.subheading),
                const SizedBox(height: 14),
                _loading
                    ? Column(
                        children: List.generate(
                          3,
                          (index) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Shimmer.fromColors(
                              baseColor: AppColors.card,
                              highlightColor: AppColors.surface,
                              child: Container(
                                height: 90,
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    : _transactions.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Text('No payments received yet.', style: AppTextStyles.body),
                          )
                        : Column(
                            children: List.generate(
                              _transactions.length,
                              (index) {
                                final item = _transactions[index] as Map<String, dynamic>;
                                final amount = item['amount'] ?? item['value'] ?? 0;
                                final sender = item['senderName'] ?? item['payer'] ?? 'Student';
                                final date = item['date'] ?? item['createdAt'] ?? '';
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => VendorTransactionDetail(transaction: item),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 16),
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(18),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.textPrimary.withOpacity(0.05),
                                          blurRadius: 16,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 24,
                                          backgroundColor: AppColors.primary.withOpacity(0.12),
                                          child: const Icon(Icons.arrow_downward, color: AppColors.primary),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(sender.toString(), style: AppTextStyles.subheading),
                                              const SizedBox(height: 6),
                                              Text(date.toString(), style: AppTextStyles.caption),
                                            ],
                                          ),
                                        ),
                                        Text('\$${amount.toString()}', style: AppTextStyles.subheading),
                                      ],
                                    ),
                                  ),
                                );
                              },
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
