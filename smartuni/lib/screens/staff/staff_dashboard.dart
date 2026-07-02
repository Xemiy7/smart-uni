import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../constants/app_constants.dart';
import '../../services/auth_service.dart';
import '../../services/announcement_service.dart';
import '../../utils/role_utils.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/cinematic_message_dialog.dart';

class StaffDashboard extends StatefulWidget {
  const StaffDashboard({super.key});

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> {
  bool _loadingAnnouncements = true;
  Map<String, dynamic> _profile = {};
  List _adminAnnouncements = [];
  List _departmentAnnouncements = [];
  List _sentHistory = [];
  String _errorMessage = '';
  String _subRole = '';

  bool get _isCampusAdmin => isCampusAdmin(subRole: _subRole);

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

  String _formatLevel(dynamic level) {
    if (level == null ||
        level.toString().isEmpty ||
        level.toString() == 'all') {
      return 'All Levels';
    }
    final value = level.toString();
    return value.endsWith('Level') ? value : '$value Level';
  }

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _loadingAnnouncements = true;
      _errorMessage = '';
    });

    try {
      final profile = await AuthService.getProfile();
      final general = await AnnouncementService.getGeneralAnnouncements();
      final subRole =
          profile['sub_role']?.toString() ?? await AuthService.getSubRole();
      final isCampusAdminUser = isCampusAdmin(subRole: subRole);
      final department = isCampusAdminUser
          ? <dynamic>[]
          : await AnnouncementService.getDepartmentAnnouncements();
      final sentHistory = await AnnouncementService.getSentMessageHistory();
      setState(() {
        _profile = profile;
        _adminAnnouncements = general;
        _departmentAnnouncements = department;
        _sentHistory = sentHistory;
        _subRole = subRole;
      });
    } catch (error) {
      setState(() {
        _errorMessage = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingAnnouncements = false;
        });
      }
    }
  }

  String _formatSubRole(String subRole) {
    switch (subRole) {
      case 'university_admin':
        return 'University Admin';
      case 'superadmin':
        return 'Superadmin';
      case 'lecturer':
        return 'Lecturer';
      default:
        return subRole;
    }
  }

  Widget _buildInfoCard() {
    final name = _profile['username']?.toString() ?? 'Staff name';
    final email = _profile['email']?.toString() ?? 'staff@smartuni.edu';
    final subRoleDisplay = _formatSubRole(_subRole);
    final departments = _profile['departments'] is List
        ? _profile['departments'] as List
        : [];
    final departmentText = departments.isNotEmpty ? departments.join(', ') : '';
    final showCredit = !_isCampusAdmin;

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Staff info',
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  subRoleDisplay.toUpperCase(),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(name, style: AppTextStyles.heading.copyWith(fontSize: 24)),
          const SizedBox(height: 8),
          Text(email, style: AppTextStyles.body),
          const SizedBox(height: 4),
          Text(
            subRoleDisplay,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          if (departmentText.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              departmentText,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (showCredit) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Credit',
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatCredit(_profile['wallet_balance']),
                    style: AppTextStyles.subheading.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatCredit(dynamic balance) {
    if (balance == null) return '0';
    if (balance is num) {
      return balance % 1 == 0
          ? balance.toInt().toString()
          : balance.toStringAsFixed(2);
    }
    return balance.toString();
  }

  Widget _buildAdminUpdates() {
    if (_loadingAnnouncements) {
      return SizedBox(
        height: 220,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: 16),
          itemBuilder: (context, index) {
            return Shimmer.fromColors(
              baseColor: AppColors.card,
              highlightColor: AppColors.surface,
              child: Container(
                width: 260,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            );
          },
        ),
      );
    }

    if (_adminAnnouncements.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text('No admin updates yet.', style: AppTextStyles.body),
      );
    }

    return SizedBox(
      height: 238,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _adminAnnouncements.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final item = _adminAnnouncements[index] as Map<String, dynamic>;
          final title = item['title']?.toString() ?? 'Update title';
          final message =
              item['content']?.toString() ??
              item['message']?.toString() ??
              'No announcement details available.';
          return SizedBox(
            width: 260,
            height: 238,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.textPrimary.withOpacity(0.05),
                    blurRadius: 18,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.campaign_outlined,
                        size: 40,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTextStyles.subheading.copyWith(
                              fontSize: 16,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Expanded(
                            child: Text(
                              message,
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: SizedBox(
                      height: 40,
                      child: ElevatedButton(
                        onPressed: () {
                          showMessageFromAnnouncement(context, item);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                        child: const Text('READ'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSentHistory() {
    if (_loadingAnnouncements) {
      return SizedBox(
        height: 160,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: 16),
          itemBuilder: (context, index) {
            return Shimmer.fromColors(
              baseColor: AppColors.card,
              highlightColor: AppColors.surface,
              child: Container(
                width: 220,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            );
          },
        ),
      );
    }

    if (_sentHistory.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text('No sent messages yet.', style: AppTextStyles.body),
      );
    }

    return SizedBox(
      height: 168,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _sentHistory.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final item = _sentHistory[index] as Map<String, dynamic>;
          final title = item['title']?.toString() ?? 'Message';
          final isGeneral =
              item['target_role'] == 'all' || item['target_department'] == null;
          final subtitle = isGeneral
              ? 'General message'
              : '${item['target_department'] ?? 'Department'} · ${_formatLevel(item['target_level'])}';
          final time = _formatTime(item['created_at']);

          return SizedBox(
            width: 220,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: () => showMessageFromAnnouncement(context, item),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isGeneral
                          ? AppColors.primary.withOpacity(0.35)
                          : Colors.green.withOpacity(0.35),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.textPrimary.withOpacity(0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isGeneral
                            ? Icons.campaign_outlined
                            : Icons.apartment_outlined,
                        color: isGeneral ? AppColors.primary : Colors.green,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        style: AppTextStyles.subheading.copyWith(fontSize: 15),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Spacer(),
                      Text(
                        time,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDepartmentUpdates() {
    if (_loadingAnnouncements) {
      return Column(
        children: List.generate(
          3,
          (index) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Shimmer.fromColors(
              baseColor: AppColors.card,
              highlightColor: AppColors.surface,
              child: Container(
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_departmentAnnouncements.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          'No department announcements yet.',
          style: AppTextStyles.body,
        ),
      );
    }

    return Column(
      children: List.generate(_departmentAnnouncements.length, (index) {
        final item = _departmentAnnouncements[index] as Map<String, dynamic>;
        final department =
            item['target_department']?.toString() ?? 'Department';
        final title = item['title']?.toString() ?? 'Department update';
        final level = _formatLevel(item['target_level']);
        final time = _formatTime(item['created_at']);
        final backgroundColor = index.isEven
            ? AppColors.primary.withOpacity(0.12)
            : AppColors.secondary.withOpacity(0.14);
        final iconColor = index.isEven
            ? AppColors.primary
            : AppColors.secondary;

        return GestureDetector(
          onTap: () => showMessageFromAnnouncement(context, item),
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: iconColor.withOpacity(0.16),
                  child: Icon(Icons.apartment, color: iconColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        department,
                        style: AppTextStyles.subheading.copyWith(fontSize: 16),
                      ),
                      const SizedBox(height: 6),
                      Text(title, style: AppTextStyles.body, maxLines: 2),
                      const SizedBox(height: 4),
                      Text(
                        level,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  time,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final schoolName = 'LEAD CITY UNIVERSITY';
    final location = 'Ibadan, Oyo State, Nigeria';
    final tagline = 'Your mind is your epitome';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('images/app background pattern 1.png'),
              fit: BoxFit.cover,
              opacity: 0.08,
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.textPrimary.withOpacity(0.05),
                            blurRadius: 14,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'images/lcu logo.jpeg',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            schoolName,
                            style: AppTextStyles.heading.copyWith(fontSize: 22),
                          ),
                          const SizedBox(height: 6),
                          Text(location, style: AppTextStyles.body),
                          const SizedBox(height: 8),
                          Text(
                            tagline,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildInfoCard(),
                const SizedBox(height: 28),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        AppConstants.chooseRecipient,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    icon: const Icon(Icons.message, color: Colors.white),
                    label: Text('Send Message', style: AppTextStyles.button),
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Text(
                      'Admin update',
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
                const SizedBox(height: 18),
                _buildAdminUpdates(),
                const SizedBox(height: 28),
                Text(
                  'Sent messages',
                  style: AppTextStyles.subheading.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 18),
                _buildSentHistory(),
                if (!_isCampusAdmin) ...[
                  const SizedBox(height: 28),
                  Text(
                    'Department messages',
                    style: AppTextStyles.subheading.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildDepartmentUpdates(),
                ],
                const SizedBox(height: 120),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }
}
