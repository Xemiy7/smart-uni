import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

class ReceiptHelpers {
  ReceiptHelpers._();

  static String referenceFor(Map<String, dynamic> txn) {
    return txn['reference_no']?.toString() ??
        (txn['txn_id'] != null
            ? 'TXN-${txn['txn_id'].toString().padLeft(6, '0')}'
            : '');
  }

  static String formatDate(Map<String, dynamic> txn) {
    return txn['timestamp']?.toString() ??
        txn['date']?.toString() ??
        txn['createdAt']?.toString() ??
        '';
  }

  static String categoryLabel(Map<String, dynamic> txn) {
    final category = txn['category']?.toString() ?? '';
    switch (category) {
      case 'feeding':
        return 'Feeding';
      case 'transfer':
        return 'Transfer';
      case 'accreditation':
        return 'Accreditation';
      default:
        return txn['txn_type']?.toString() == 'credit' ? 'Credit' : 'Payment';
    }
  }

  static bool isSuccessful(Map<String, dynamic> txn) {
    final status = (txn['status']?.toString() ?? 'completed').toLowerCase();
    return status == 'completed';
  }

  static String titleFor(Map<String, dynamic> txn) {
    return txn['counterparty_name']?.toString() ??
        txn['restaurant_name']?.toString() ??
        txn['description']?.toString() ??
        categoryLabel(txn);
  }

  static Map<String, dynamic> detailArgs(Map<String, dynamic> txn) {
    final isCredit = txn['txn_type']?.toString() == 'credit';
    final category = txn['category']?.toString() ?? '';
    return {
      'amount': txn['amount'],
      'reference_no': referenceFor(txn),
      'reference': referenceFor(txn),
      'recipientName': titleFor(txn),
      'description': txn['description']?.toString() ?? categoryLabel(txn),
      'date': formatDate(txn),
      'timestamp': formatDate(txn),
      'status': isSuccessful(txn) ? 'Completed' : 'Failed',
      'txn_type': txn['txn_type']?.toString() ?? 'debit',
      'category': category,
      'label': isCredit ? 'Accreditation / Credit' : categoryLabel(txn),
    };
  }

  static Color amountColor(Map<String, dynamic> txn) {
    return isSuccessful(txn) ? Colors.green : AppColors.error;
  }

  static String amountPrefix(Map<String, dynamic> txn) {
    return txn['txn_type']?.toString() == 'credit' ? '+' : '-';
  }

  static IconData iconFor(Map<String, dynamic> txn) {
    if (txn['txn_type']?.toString() == 'credit') {
      return Icons.add_circle_outline;
    }
    if (txn['category']?.toString() == 'transfer') {
      return Icons.swap_horiz;
    }
    return Icons.restaurant;
  }
}

class ReceiptCompactCard extends StatelessWidget {
  final Map<String, dynamic> transaction;

  const ReceiptCompactCard({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) {
    final txn = transaction;
    final amount = double.tryParse(txn['amount']?.toString() ?? '0') ?? 0;
    final successful = ReceiptHelpers.isSuccessful(txn);
    final amountColor = ReceiptHelpers.amountColor(txn);
    final prefix = ReceiptHelpers.amountPrefix(txn);

    return Container(
      width: 168,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: successful
            ? Colors.green.withOpacity(0.06)
            : AppColors.error.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: successful
              ? Colors.green.withOpacity(0.35)
              : AppColors.error.withOpacity(0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                ReceiptHelpers.iconFor(txn),
                size: 18,
                color: amountColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  ReceiptHelpers.categoryLabel(txn),
                  style: AppTextStyles.caption.copyWith(color: amountColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            ReceiptHelpers.titleFor(txn),
            style: AppTextStyles.subheading.copyWith(fontSize: 14),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
          Text(
            '$prefix₦${amount.toStringAsFixed(2)}',
            style: AppTextStyles.subheading.copyWith(
              color: amountColor,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            successful ? 'Successful' : 'Failed',
            style: AppTextStyles.caption.copyWith(color: amountColor),
          ),
        ],
      ),
    );
  }
}

class ReceiptListTile extends StatelessWidget {
  final Map<String, dynamic> transaction;
  final VoidCallback onTap;

  const ReceiptListTile({
    super.key,
    required this.transaction,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final txn = transaction;
    final amount = double.tryParse(txn['amount']?.toString() ?? '0') ?? 0;
    final successful = ReceiptHelpers.isSuccessful(txn);
    final amountColor = ReceiptHelpers.amountColor(txn);
    final prefix = ReceiptHelpers.amountPrefix(txn);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: successful
              ? Colors.green.withOpacity(0.06)
              : AppColors.error.withOpacity(0.06),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: successful
                ? Colors.green.withOpacity(0.35)
                : AppColors.error.withOpacity(0.35),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: amountColor.withOpacity(0.12),
              child: Icon(ReceiptHelpers.iconFor(txn), color: amountColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ReceiptHelpers.titleFor(txn),
                    style: AppTextStyles.subheading,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${ReceiptHelpers.categoryLabel(txn)} · Ref: ${ReceiptHelpers.referenceFor(txn)}',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    successful ? 'Successful' : 'Unsuccessful',
                    style: AppTextStyles.caption.copyWith(color: amountColor),
                  ),
                ],
              ),
            ),
            Text(
              '$prefix₦${amount.toStringAsFixed(2)}',
              style: AppTextStyles.subheading.copyWith(color: amountColor),
            ),
          ],
        ),
      ),
    );
  }
}
