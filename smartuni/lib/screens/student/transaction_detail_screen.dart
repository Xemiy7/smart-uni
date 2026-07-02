import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';

class TransactionDetailScreen extends StatelessWidget {
  final Map<String, dynamic> transaction;

  const TransactionDetailScreen({
    super.key,
    this.transaction = const {},
  });

  String _reference() {
    return transaction['reference_no']?.toString() ??
        transaction['reference']?.toString() ??
        (transaction['txn_id'] != null
            ? 'TXN-${transaction['txn_id'].toString().padLeft(6, '0')}'
            : '');
  }

  @override
  Widget build(BuildContext context) {
    final tx = transaction;
    final amount =
        double.tryParse(tx['amount']?.toString() ?? '0') ?? 0;
    final status = tx['status']?.toString() ?? 'Completed';
    final isCredit = tx['txn_type']?.toString() == 'credit';
    final prefix = isCredit ? '+' : '-';
    final isSuccessful = status.toLowerCase() == 'completed';
    final statusColor = isSuccessful ? Colors.green : AppColors.error;
    final date = tx['timestamp']?.toString() ??
        tx['date']?.toString() ??
        tx['createdAt']?.toString() ??
        '';
    final reference = _reference();
    final recipient = tx['recipientName']?.toString() ??
        tx['restaurant_name']?.toString() ??
        tx['counterparty_name']?.toString() ??
        'Unknown';
    final detailLabel = tx['label']?.toString() ??
        (tx['category']?.toString() == 'transfer'
            ? 'Transfer party'
            : tx['category']?.toString() == 'accreditation'
                ? 'Source'
                : 'Restaurant');
    final description =
        tx['description']?.toString() ?? 'Feeding payment';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Receipt'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Amount', style: AppTextStyles.caption),
                    const SizedBox(height: 8),
                    Text(
                      '$prefix₦${amount.toStringAsFixed(2)}',
                      style: AppTextStyles.heading.copyWith(
                        fontSize: 32,
                        color: isSuccessful ? Colors.green : AppColors.error,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildDetailChip(status, statusColor),
                        if (reference.isNotEmpty)
                          _buildDetailChip('Ref: $reference', AppColors.border),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text('Receipt details', style: AppTextStyles.subheading),
              const SizedBox(height: 16),
              _buildInfoRow(detailLabel, recipient),
              _buildInfoRow('Description', description),
              _buildInfoRow('Date', date),
              if (reference.isNotEmpty)
                _buildInfoRow('Reference', reference),
              _buildInfoRow('Status', status),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: 6),
          Text(value, style: AppTextStyles.body),
        ],
      ),
    );
  }

  Widget _buildDetailChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: AppTextStyles.caption.copyWith(color: AppColors.textPrimary),
      ),
    );
  }
}
