import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_text_styles.dart';
import '../../services/wallet_service.dart';
import '../../utils/receipt_helpers.dart';

class FeedingReceiptsScreen extends StatefulWidget {
  const FeedingReceiptsScreen({super.key});

  @override
  State<FeedingReceiptsScreen> createState() => _FeedingReceiptsScreenState();
}

class _FeedingReceiptsScreenState extends State<FeedingReceiptsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _transactions = [];

  @override
  void initState() {
    super.initState();
    _loadReceipts();
  }

  Future<void> _loadReceipts() async {
    setState(() => _loading = true);
    try {
      final transactions = await WalletService.getTransactionHistory();
      if (!mounted) return;
      setState(() => _transactions = transactions);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load receipts.')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openReceiptDetail(Map<String, dynamic> txn) {
    Navigator.pushNamed(
      context,
      AppConstants.studentTransactionDetail,
      arguments: ReceiptHelpers.detailArgs(txn),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Receipts'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadReceipts,
        child: _loading
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 200),
                  Center(child: CircularProgressIndicator()),
                ],
              )
            : _transactions.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 80),
                      Icon(
                        Icons.receipt_long,
                        size: 64,
                        color: AppColors.primary.withOpacity(0.4),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No receipts yet',
                        style: AppTextStyles.heading.copyWith(fontSize: 22),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Feeding payments, transfers, and wallet credits will appear here.',
                        style: AppTextStyles.body,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                    children: [
                      Text(
                        'All receipts',
                        style: AppTextStyles.subheading.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tap a receipt for full details',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: 16),
                      ..._transactions.map(
                        (txn) => ReceiptListTile(
                          transaction: txn,
                          onTap: () => _openReceiptDetail(txn),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
