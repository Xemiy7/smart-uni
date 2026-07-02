import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/wallet_service.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  bool _loading = true;
  double _balance = 0.0;
  List<Map<String, dynamic>> _transactions = [];

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  Future<void> _loadWallet() async {
    setState(() => _loading = true);
    try {
      final balanceData = await WalletService.getBalance();
      final history = await WalletService.getTransactionHistory();
      setState(() {
        _balance = double.tryParse(balanceData['balance']?.toString() ?? '0') ?? 0.0;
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
                              Container(height: 20, width: 140, color: AppColors.primaryLight),
                              const SizedBox(height: 14),
                              Container(height: 34, width: 180, color: AppColors.primaryLight),
                            ],
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Current balance', style: AppTextStyles.body.copyWith(color: AppColors.onPrimary)),
                            const SizedBox(height: 14),
                            Text('\$${_balance.toStringAsFixed(2)}', style: AppTextStyles.heading.copyWith(color: AppColors.onPrimary, fontSize: 36)),
                            const SizedBox(height: 18),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.pushNamed(context, AppConstants.studentSetAmount);
                                },
                                child: const Text('Send money'),
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 28),
                Text('Transaction history', style: AppTextStyles.subheading),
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
                            child: Text('No recent transactions yet.', style: AppTextStyles.body),
                          )
                        : Column(
                            children: List.generate(
                              _transactions.length,
                              (index) {
                                final item = _transactions[index];
                                final amount = item['amount'] ?? item['value'] ?? item['balance'] ?? 0;
                                final desc = item['description'] ?? item['note'] ?? 'Transfer';
                                final date = item['date'] ?? item['createdAt'] ?? item['transactionDate'] ?? '';
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.pushNamed(
                                      context,
                                      AppConstants.studentTransactionDetail,
                                      arguments: item,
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
                                          child: const Icon(Icons.arrow_upward, color: AppColors.primary),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(desc.toString(), style: AppTextStyles.subheading),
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
