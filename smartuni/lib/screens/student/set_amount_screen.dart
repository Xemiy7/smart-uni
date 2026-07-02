import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';

class SetAmountScreen extends StatefulWidget {
  final Map<String, dynamic>? vendorInfo;
  final String? recipientId;
  const SetAmountScreen({super.key, this.vendorInfo, this.recipientId});

  @override
  State<SetAmountScreen> createState() => _SetAmountScreenState();
}

class _SetAmountScreenState extends State<SetAmountScreen> {
  final TextEditingController _amountController = TextEditingController();
  Map<String, dynamic>? _vendorInfo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is Map<String, dynamic>) {
      _vendorInfo = arguments;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _goToPin() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount.')),
      );
      return;
    }

    final recipientId = _vendorInfo?['id']?.toString() ?? 'vendor-123';
    final recipientName = _vendorInfo?['name']?.toString() ?? 'Campus vendor';
    final result = await Navigator.pushNamed<bool>(
      context,
      AppConstants.studentTransactionPin,
      arguments: {
        'recipientId': recipientId,
        'recipientName': recipientName,
        'amount': amount,
      },
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transfer successful.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendorName = widget.vendorInfo?['name']?.toString() ?? 'Campus vendor';
    final vendorLocation = widget.vendorInfo?['location']?.toString() ?? 'On campus merchant';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Send money'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Recipient', style: AppTextStyles.caption),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.primary.withOpacity(0.12),
                      child: const Icon(Icons.store, color: AppColors.primary),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(vendorName, style: AppTextStyles.subheading),
                          const SizedBox(height: 6),
                          Text(vendorLocation, style: AppTextStyles.body),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              Text('Amount', style: AppTextStyles.caption),
              const SizedBox(height: 10),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  hintText: 'Enter amount',
                  prefixText: '\$',
                ),
              ),
              const Spacer(),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _goToPin,
                  child: Text('Proceed', style: AppTextStyles.button),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
