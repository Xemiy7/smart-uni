import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/admin_service.dart';

class AdminTransactionsScreen extends StatefulWidget {
  const AdminTransactionsScreen({super.key});

  @override
  State<AdminTransactionsScreen> createState() => _AdminTransactionsScreenState();
}

class _AdminTransactionsScreenState extends State<AdminTransactionsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _transactions = [];
  String _searchTerm = '';
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() => _loading = true);
    try {
      final data = await AdminService.getAllTransactions();
      setState(() => _transactions = data.cast<Map<String, dynamic>>());
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load transactions: ${error.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredTransactions {
    final search = _searchTerm.toLowerCase();
    return _transactions.where((tx) {
      final sender = tx['senderName']?.toString().toLowerCase() ?? '';
      final amount = tx['amount']?.toString().toLowerCase() ?? '';
      final status = tx['status']?.toString().toLowerCase() ?? '';
      final matchesSearch = sender.contains(search) || amount.contains(search);
      final matchesFilter = _filterStatus == 'all' || status == _filterStatus;
      return matchesSearch && matchesFilter;
    }).toList();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.green;
    }
  }

  void _showTransactionDetail(Map<String, dynamic> tx) {
    final sender = tx['senderName']?.toString() ?? 'Unknown';
    final receiver = tx['receiverName']?.toString() ?? 'Unknown';
    final amount = tx['amount']?.toString() ?? '0';
    final status = tx['status']?.toString() ?? 'completed';
    final type = tx['type']?.toString() ?? 'transfer';
    final date = tx['date']?.toString() ?? '';

    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Transaction details'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Amount: \$$amount', style: AppTextStyles.body),
              const SizedBox(height: 8),
              Text('Sender: $sender', style: AppTextStyles.body),
              const SizedBox(height: 8),
              Text('Receiver: $receiver', style: AppTextStyles.body),
              const SizedBox(height: 8),
              Text('Type: $type', style: AppTextStyles.body),
              const SizedBox(height: 8),
              Text('Status: $status', style: AppTextStyles.body),
              const SizedBox(height: 8),
              Text('Date: $date', style: AppTextStyles.body),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ],
        );
      },
    );
  }

  Widget _buildTransactionCard(Map<String, dynamic> tx) {
    final sender = tx['senderName']?.toString() ?? 'Unknown';
    final receiver = tx['receiverName']?.toString() ?? 'Unknown';
    final amount = tx['amount']?.toString() ?? '0';
    final type = tx['type']?.toString() ?? 'transfer';
    final status = tx['status']?.toString() ?? 'completed';
    final date = tx['date']?.toString() ?? '';
    final statusColor = _statusColor(status);

    return GestureDetector(
      onTap: () => _showTransactionDetail(tx),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withOpacity(0.05),
              blurRadius: 16,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('\$$amount', style: AppTextStyles.subheading)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(status.toUpperCase(), style: AppTextStyles.caption.copyWith(color: statusColor)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('From: $sender', style: AppTextStyles.body),
            const SizedBox(height: 4),
            Text('To: $receiver', style: AppTextStyles.body),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(type, style: AppTextStyles.caption),
                const Spacer(),
                Text(date, style: AppTextStyles.caption),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactions = _filteredTransactions;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Transactions'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadTransactions,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.surface,
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Search by sender or amount',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                  ),
                  onChanged: (value) => setState(() => _searchTerm = value),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _filterStatus,
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(20)), borderSide: BorderSide.none),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All')),
                    DropdownMenuItem(value: 'completed', child: Text('Completed')),
                    DropdownMenuItem(value: 'pending', child: Text('Pending')),
                    DropdownMenuItem(value: 'failed', child: Text('Failed')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _filterStatus = value);
                  },
                ),
                const SizedBox(height: 24),
                if (_loading)
                  Column(
                    children: List.generate(
                      4,
                      (index) => Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Shimmer.fromColors(
                          baseColor: AppColors.card,
                          highlightColor: AppColors.surface,
                          child: Container(
                            height: 120,
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else if (transactions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 60),
                    child: Text('No transactions match your criteria.', style: AppTextStyles.body),
                  )
                else
                  Column(
                    children: transactions.map(_buildTransactionCard).toList(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
