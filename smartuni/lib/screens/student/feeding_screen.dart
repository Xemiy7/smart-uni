import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/wallet_service.dart';
import '../../services/api_client.dart';
import '../../utils/app_theme_extensions.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/themed_page_background.dart';
import '../../utils/receipt_helpers.dart';

class FeedingScreen extends StatefulWidget {
  const FeedingScreen({super.key});

  @override
  State<FeedingScreen> createState() => _FeedingScreenState();
}

class _FeedingScreenState extends State<FeedingScreen> {
  bool _loading = true;
  bool _hideBalance = false;
  int _selectedTab = 1;
  double _balance = 0;
  String _error = '';
  List<Map<String, dynamic>> _vendors = [];
  List<Map<String, dynamic>> _transactions = [];
  double _transferRemainingToday = 7000;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      final balanceData = await WalletService.getBalance();
      final vendors = await getVendors();
      final transactions = await WalletService.getTransactionHistory();
      double remaining = 7000;
      try {
        final limitData = await WalletService.getTransferDailyLimit();
        remaining = double.tryParse(
              limitData['remaining_today']?.toString() ?? '7000',
            ) ??
            7000;
      } catch (_) {}
      setState(() {
        _balance =
            double.tryParse(balanceData['balance']?.toString() ?? '0') ?? 0;
        _vendors = vendors;
        _transactions = transactions;
        _transferRemainingToday = remaining;
      });
    } catch (error) {
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  static Future<List<Map<String, dynamic>>> getVendors() async {
    final response = await ApiClient.get('/vendors/list');
    if (response is! List) return [];
    return response
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static String _vendorIdFrom(Map<String, dynamic> vendor) {
    for (final key in ['vendor_id', 'vendorId', 'id']) {
      final value = vendor[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return '';
  }

  void _onTabSelected(int index) {
    if (_selectedTab == index && index == 1) return;
    setState(() => _selectedTab = index);
    if (index == 0) {
      _showTransferOptions();
    }
  }

  Future<void> _showTransferOptions() async {
    final choice = await showGlassBottomSheet<String>(
      context: context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Transfer funds',
            style: AppTextStyles.heading.copyWith(fontSize: 22),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Daily limit remaining: ₦${_transferRemainingToday.toStringAsFixed(2)}',
            style: AppTextStyles.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pop(context, 'send'),
              icon: const Icon(Icons.arrow_upward),
              label: const Text('Send money'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pop(context, 'receive'),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Receive money'),
            ),
          ),
        ],
      ),
    );

    if (!mounted || choice == null) return;

    if (choice == 'send') {
      await Navigator.pushNamed(
        context,
        AppConstants.studentTransferAmount,
        arguments: {'remainingToday': _transferRemainingToday},
      );
      _loadData();
    } else if (choice == 'receive') {
      await Navigator.pushNamed(context, AppConstants.studentTransferScan);
      _loadData();
    }
  }

  void _openPayment(Map<String, dynamic> vendor) {
    final vendorId = _vendorIdFrom(vendor);
    if (vendorId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not identify this restaurant.')),
      );
      return;
    }

    Navigator.pushNamed(
      context,
      AppConstants.paymentAmount,
      arguments: {
        'vendorId': vendorId,
        'restaurantName': vendor['business_name']?.toString() ?? 'Restaurant',
      },
    );
  }

  Widget _buildTabButton(String label, int index) {
    final selected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => _onTabSelected(index),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : context.cardSurface,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: selected ? AppColors.primary : Theme.of(context).dividerColor,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTextStyles.subheading.copyWith(
              color: selected ? AppColors.onPrimary : context.primaryText,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  void _openAllReceipts() {
    Navigator.pushNamed(context, AppConstants.studentFeedingReceipts)
        .then((_) => _loadData());
  }

  Widget _buildReceiptsPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: _openAllReceipts,
          behavior: HitTestBehavior.opaque,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Receipts history',
                      style: AppTextStyles.subheading.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap to view all · Swipe to preview',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: AppColors.primary),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          height: 148,
          decoration: BoxDecoration(
            color: context.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: _transactions.isEmpty
              ? GestureDetector(
                  onTap: _openAllReceipts,
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: Text(
                      'No receipts yet. Tap to open receipts.',
                      style: AppTextStyles.body,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    itemCount: _transactions.length,
                    itemBuilder: (context, index) {
                      return ReceiptCompactCard(
                        transaction: _transactions[index],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildSectionContent() {
    if (_selectedTab == 0) {
      return _buildTransferPrompt();
    }
    return _buildReceiptsPreview();
  }

  Widget _buildTransferPrompt() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: context.isDarkMode
            ? Border.all(color: Theme.of(context).dividerColor)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Send or receive money',
            style: AppTextStyles.subheading.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            'Transfer funds to other students using a QR code. Daily send limit: ₦7,000.',
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 8),
          Text(
            'Remaining today: ₦${_transferRemainingToday.toStringAsFixed(2)}',
            style: AppTextStyles.caption.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _showTransferOptions,
              child: const Text('Send or Receive'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVendorGrid() {
    if (_vendors.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: context.cardSurface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          'No restaurants available yet',
          style: AppTextStyles.body,
          textAlign: TextAlign.center,
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _vendors.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.85,
      ),
      itemBuilder: (context, index) {
        final vendor = _vendors[index];
        final businessName =
            vendor['business_name']?.toString() ?? 'Restaurant';
        return GestureDetector(
          onTap: () => _openPayment(vendor),
          child: Container(
            decoration: BoxDecoration(
              color: context.cardSurface,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: context.isDarkMode ? 0.2 : 0.05,
                  ),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 110,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(22),
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.restaurant_menu,
                      size: 44,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    businessName,
                    style: AppTextStyles.subheading.copyWith(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: context.pageBackground,
      body: SafeArea(
        child: ThemedPageBackground(
          child: RefreshIndicator(
            onRefresh: _loadData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'BALANCE',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 28,
                    ),
                    decoration: BoxDecoration(
                      color: context.cardSurface,
                      borderRadius: BorderRadius.circular(24),
                      border: context.isDarkMode
                          ? Border.all(color: Theme.of(context).dividerColor)
                          : null,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: context.isDarkMode ? 0.2 : 0.05,
                          ),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: _loading
                        ? Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _hideBalance
                                        ? '₦******'
                                        : '₦${_balance.toStringAsFixed(2)}',
                                    style: AppTextStyles.heading.copyWith(
                                      fontSize: 34,
                                      color: context.primaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Available balance',
                                    style: AppTextStyles.body.copyWith(
                                      color: context.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                              IconButton(
                                onPressed: () => setState(
                                  () => _hideBalance = !_hideBalance,
                                ),
                                icon: Icon(
                                  _hideBalance
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      _buildTabButton('TRANSACTION', 0),
                      const SizedBox(width: 12),
                      _buildTabButton('RECEIPTS', 1),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildSectionContent(),
                  const SizedBox(height: 24),
                  Text(
                    'Restaurants',
                    style: AppTextStyles.subheading.copyWith(
                      color: context.primaryText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _error.isNotEmpty
                      ? Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.error.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            _error,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                        )
                      : _buildVendorGrid(),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 1),
    );
  }
}
