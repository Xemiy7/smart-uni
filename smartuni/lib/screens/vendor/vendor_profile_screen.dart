import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_text_styles.dart';

class VendorProfileScreen extends StatefulWidget {
  const VendorProfileScreen({super.key});

  @override
  State<VendorProfileScreen> createState() => _VendorProfileScreenState();
}

class _VendorProfileScreenState extends State<VendorProfileScreen> {
  bool _loading = true;
  String _vendorId = 'vendor_001';
  String _vendorName = 'SmartUni Vendor';
  String _vendorEmail = 'vendor@smartuni.app';
  String _vendorPhone = '+1 234 567 890';
  String _vendorCategory = 'Campus vendor';

  @override
  void initState() {
    super.initState();
    _loadVendorProfile();
  }

  Future<void> _loadVendorProfile() async {
    setState(() {
      _loading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _vendorId = prefs.getString('vendor_id') ?? _vendorId;
        _vendorName = prefs.getString('vendor_name') ?? _vendorName;
        _vendorEmail = prefs.getString('vendor_email') ?? _vendorEmail;
        _vendorPhone = prefs.getString('vendor_phone') ?? _vendorPhone;
        _vendorCategory = prefs.getString('vendor_category') ?? _vendorCategory;
      });
    } catch (_) {
      // ignore errors and keep defaults
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          Text(value, style: AppTextStyles.body),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Vendor profile'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadVendorProfile,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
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
                      Text('Business details', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: AppColors.primary.withOpacity(0.12),
                            child: const Icon(Icons.storefront, color: AppColors.primary, size: 28),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_vendorName, style: AppTextStyles.heading),
                                const SizedBox(height: 4),
                                Text(_vendorCategory, style: AppTextStyles.body),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Text('Vendor ID', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      Text(_vendorId, style: AppTextStyles.body),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text('Contact information', style: AppTextStyles.subheading),
                const SizedBox(height: 18),
                _loading
                    ? Column(
                        children: [
                          Container(height: 18, width: double.infinity, decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12))),
                          const SizedBox(height: 14),
                          Container(height: 18, width: double.infinity, decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12))),
                        ],
                      )
                    : Column(
                        children: [
                          _buildInfoRow('Email', _vendorEmail),
                          _buildInfoRow('Phone', _vendorPhone),
                        ],
                      ),
                const SizedBox(height: 28),
                Text('Quick access', style: AppTextStyles.subheading),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.qr_code, color: AppColors.primary),
                        title: const Text('View QR code'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pushNamed(context, AppConstants.vendorQr),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.account_balance_wallet, color: AppColors.primary),
                        title: const Text('Vendor wallet'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pushNamed(context, AppConstants.vendorWallet),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _loading ? null : () => Navigator.pushNamed(context, AppConstants.vendorSetPrice),
                    child: Text('Update price settings', style: AppTextStyles.button),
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
