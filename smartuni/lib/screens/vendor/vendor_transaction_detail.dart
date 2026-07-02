import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';

class VendorTransactionDetail extends StatelessWidget {
  final Map<String, dynamic> transaction;
  const VendorTransactionDetail({super.key, required this.transaction});

  String _referenceNo() {
    return transaction['reference_no']?.toString() ??
        transaction['session_reference']?.toString() ??
        (transaction['txn_id'] != null
            ? 'TXN-${transaction['txn_id'].toString().padLeft(6, '0')}'
            : '');
  }

  @override
  Widget build(BuildContext context) {
    final amount = transaction['amount']?.toString() ?? '0';
    final description = transaction['description']?.toString() ?? 'Feeding payment';
    final referenceNo = _referenceNo();
    final timestamp = transaction['timestamp']?.toString() ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Receipt'),
        backgroundColor: AppColors.primary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Icon(Icons.receipt_long, size: 48, color: AppColors.primary),
                  const SizedBox(height: 16),
                  Text(
                    '₦$amount',
                    style: AppTextStyles.heading.copyWith(fontSize: 32),
                  ),
                  const SizedBox(height: 12),
                  if (referenceNo.isNotEmpty)
                    Text(
                      'Reference: $referenceNo',
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(description, style: AppTextStyles.caption),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    'Date: $timestamp',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
