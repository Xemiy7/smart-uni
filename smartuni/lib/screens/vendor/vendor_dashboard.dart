import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/announcement_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/bottom_nav_bar.dart';

class VendorDashboard extends StatefulWidget {
  const VendorDashboard({super.key});

  @override
  State<VendorDashboard> createState() => _VendorDashboardState();
}

class _VendorDashboardState extends State<VendorDashboard> {
  bool _loading = true;
  Map<String, dynamic> _profile = {};
  List _announcements = [];
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _loading = true;
      _errorMessage = '';
      _profile = {};
    });

    try {
      final profile = await AuthService.getProfile();
      final general = await AnnouncementService.getGeneralAnnouncements();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _announcements = general;
      });
    } catch (error) {
      setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatTime(dynamic createdAt) {
    if (createdAt == null) return '';
    final dt = DateTime.tryParse(createdAt.toString());
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  Widget? _profileImageWidget() {
    final raw = _profile['profile_image']?.toString() ?? '';
    if (raw.isEmpty) return null;
    try {
      final base64Data = raw.contains(',') ? raw.split(',').last : raw;
      final bytes = base64Decode(base64Data);
      return ClipOval(
        child: Image.memory(bytes, width: 56, height: 56, fit: BoxFit.cover),
      );
    } catch (_) {
      return null;
    }
  }

  Widget _buildInfoCard() {
    final name = _profile['username']?.toString() ?? 'Vendor';
    final email = _profile['email']?.toString() ?? '';
    final restaurant = _profile['business_name']?.toString() ?? 'Restaurant';
    final image = _profileImageWidget();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary.withOpacity(0.12),
                child: image ??
                    const Icon(Icons.storefront, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTextStyles.heading.copyWith(fontSize: 20)),
                    const SizedBox(height: 4),
                    Text(email, style: AppTextStyles.caption),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Vendor',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            restaurant,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Restaurant partner',
            style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncements() {
    if (_loading) {
      return SizedBox(
        height: 180,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 2,
          separatorBuilder: (_, __) => const SizedBox(width: 16),
          itemBuilder: (_, __) => Shimmer.fromColors(
            baseColor: AppColors.card,
            highlightColor: AppColors.surface,
            child: Container(
              width: 260,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ),
      );
    }

    if (_announcements.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'No general announcements yet.',
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
      );
    }

    return SizedBox(
      height: 220,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _announcements.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final item = _announcements[index] as Map<String, dynamic>;
          final title = item['title']?.toString() ?? 'Announcement';
          final content = item['content']?.toString() ?? '';
          final time = _formatTime(item['created_at']);

          return Container(
            width: 260,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.textPrimary.withOpacity(0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'General',
                  style: AppTextStyles.caption.copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: AppTextStyles.subheading,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Text(
                    content,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(time, style: AppTextStyles.caption),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadDashboardData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome back', style: AppTextStyles.body),
                const SizedBox(height: 4),
                Text(
                  _profile['business_name']?.toString() ?? 'Restaurant',
                  style: AppTextStyles.heading,
                ),
                const SizedBox(height: 24),
                _buildInfoCard(),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Text(
                      'General updates',
                      style: AppTextStyles.subheading.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const Spacer(),
                    if (_errorMessage.isNotEmpty)
                      Text(
                        _errorMessage,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildAnnouncements(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }
}
