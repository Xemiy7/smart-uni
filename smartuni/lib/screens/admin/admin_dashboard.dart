import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_text_styles.dart';
import '../../services/admin_service.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  bool _loading = true;
  int _totalStudents = 0;
  int _totalVendors = 0;
  int _totalTransactions = 0;
  int _activeUsers = 0;
  List<Map<String, dynamic>> _recentTransactions = [];
  int _navigationIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);
    try {
      final users = await AdminService.getAllUsers();
      final transactions = await AdminService.getAllTransactions();
      final students = users
          .where((item) => item['role']?.toString().toLowerCase() == 'student')
          .length;
      final vendors = users
          .where((item) => item['role']?.toString().toLowerCase() == 'vendor')
          .length;
      final active = users
          .where((item) => item['status']?.toString().toLowerCase() == 'active')
          .length;

      setState(() {
        _totalStudents = students;
        _totalVendors = vendors;
        _activeUsers = active;
        _totalTransactions = transactions.length;
        _recentTransactions = transactions
            .cast<Map<String, dynamic>>()
            .take(4)
            .toList();
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load admin dashboard: ${error.toString()}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _navigateTo(int index) {
    setState(() {
      _navigationIndex = index;
    });

    switch (index) {
      case 0:
        break;
      case 1:
        Navigator.pushNamed(context, AppConstants.adminUsers);
        break;
      case 2:
        Navigator.pushNamed(context, AppConstants.adminAnnouncements);
        break;
      case 3:
        Navigator.pushNamed(context, AppConstants.adminTransactions);
        break;
      case 4:
        Navigator.pushNamed(context, AppConstants.adminProfile);
        break;
    }
  }

  Widget _buildMetricCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTextStyles.caption.copyWith(color: AppColors.onPrimary),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: AppTextStyles.heading.copyWith(
                color: AppColors.onPrimary,
                fontSize: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(String title, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 110,
          margin: const EdgeInsets.all(6),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withOpacity(0.06),
                blurRadius: 16,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary.withOpacity(0.14),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              Text(title, style: AppTextStyles.subheading),
              const Spacer(),
              Text(
                'Open',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionCard(Map<String, dynamic> txn) {
    final sender = txn['senderName']?.toString() ?? 'Unknown';
    final receiver = txn['receiverName']?.toString() ?? 'Unknown';
    final amount = txn['amount']?.toString() ?? '0';
    final date = txn['date']?.toString() ?? '';

    return Container(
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
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primary.withOpacity(0.14),
            child: const Icon(Icons.swap_horiz, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('₦$amount', style: AppTextStyles.subheading),
                const SizedBox(height: 6),
                Text('$sender → $receiver', style: AppTextStyles.body),
              ],
            ),
          ),
          Text(date, style: AppTextStyles.caption),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'images/app background pattern 1.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: _loadDashboard,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Welcome back,', style: AppTextStyles.body),
                              const SizedBox(height: 6),
                              Text(
                                'Admin officer',
                                style: AppTextStyles.heading,
                              ),
                            ],
                          ),
                        ),
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.surface,
                          child: ClipOval(
                            child: Image.asset(
                              'images/lcu logo.jpeg',
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    _loading
                        ? Shimmer.fromColors(
                            baseColor: AppColors.surface,
                            highlightColor: AppColors.background,
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    _buildMetricCard(
                                      'Students',
                                      '---',
                                      AppColors.primary,
                                    ),
                                    const SizedBox(width: 14),
                                    _buildMetricCard(
                                      'Vendors',
                                      '---',
                                      AppColors.secondary,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    _buildMetricCard(
                                      'Transactions',
                                      '---',
                                      AppColors.accent,
                                    ),
                                    const SizedBox(width: 14),
                                    _buildMetricCard(
                                      'Active users',
                                      '---',
                                      AppColors.secondary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        : Column(
                            children: [
                              Row(
                                children: [
                                  _buildMetricCard(
                                    'Students',
                                    _totalStudents.toString(),
                                    AppColors.primary,
                                  ),
                                  const SizedBox(width: 14),
                                  _buildMetricCard(
                                    'Vendors',
                                    _totalVendors.toString(),
                                    AppColors.secondary,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  _buildMetricCard(
                                    'Transactions',
                                    _totalTransactions.toString(),
                                    AppColors.accent,
                                  ),
                                  const SizedBox(width: 14),
                                  _buildMetricCard(
                                    'Active users',
                                    _activeUsers.toString(),
                                    AppColors.secondary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                    const SizedBox(height: 28),
                    Text('Quick actions', style: AppTextStyles.subheading),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: (MediaQuery.of(context).size.width - 72) / 2,
                          child: _buildActionButton(
                            'Manage Users',
                            Icons.group,
                            () => Navigator.pushNamed(
                              context,
                              AppConstants.adminUsers,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: (MediaQuery.of(context).size.width - 72) / 2,
                          child: _buildActionButton(
                            'Announcements',
                            Icons.message,
                            () => Navigator.pushNamed(
                              context,
                              AppConstants.adminAnnouncements,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: (MediaQuery.of(context).size.width - 72) / 2,
                          child: _buildActionButton(
                            'Transactions',
                            Icons.receipt_long,
                            () => Navigator.pushNamed(
                              context,
                              AppConstants.adminTransactions,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: (MediaQuery.of(context).size.width - 72) / 2,
                          child: _buildActionButton(
                            'Upload',
                            Icons.cloud_upload,
                            () => Navigator.pushNamed(
                              context,
                              AppConstants.adminUpload,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: (MediaQuery.of(context).size.width - 72) / 2,
                          child: _buildActionButton(
                            'Broadcast Message',
                            Icons.campaign,
                            () => Navigator.pushNamed(
                              context,
                              AppConstants.adminBroadcast,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    Text('Recent activity', style: AppTextStyles.subheading),
                    const SizedBox(height: 16),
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
                                    height: 110,
                                    decoration: BoxDecoration(
                                      color: AppColors.card,
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        : _recentTransactions.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Text(
                              'No recent transactions available.',
                              style: AppTextStyles.body,
                            ),
                          )
                        : Column(
                            children: _recentTransactions
                                .map(_buildTransactionCard)
                                .toList(),
                          ),
                    const SizedBox(height: 120),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: CurvedNavigationBar(
        index: _navigationIndex,
        backgroundColor: AppColors.background,
        color: AppColors.primary,
        buttonBackgroundColor: AppColors.primaryDark,
        height: 62,
        items: const [
          Icon(Icons.home, size: 28, color: AppColors.onPrimary),
          Icon(Icons.group, size: 28, color: AppColors.onPrimary),
          Icon(Icons.message, size: 28, color: AppColors.onPrimary),
          Icon(Icons.receipt_long, size: 28, color: AppColors.onPrimary),
          Icon(Icons.person, size: 28, color: AppColors.onPrimary),
        ],
        onTap: _navigateTo,
      ),
    );
  }
}
