import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/auth_service.dart';
import '../../services/announcement_service.dart';
import '../../utils/app_theme_extensions.dart';
import '../../utils/matric_utils.dart';
import '../../utils/social_rank.dart';
import '../../widgets/themed_page_background.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/profile_quote_box.dart';
import '../../widgets/social_count_slider.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  bool _loadingAnnouncements = true;
  Map<String, dynamic> _profile = {};
  List _adminAnnouncements = [];
  List _departmentAnnouncements = [];
  String _errorMessage = '';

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
    if (level == null || level.toString().isEmpty || level.toString() == 'all') {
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
      _profile = {}; // Clear previous profile data
    });

    try {
      final profile = await AuthService.getProfile();
      final general = await AnnouncementService.getGeneralAnnouncements();
      final department =
          await AnnouncementService.getDepartmentAnnouncements();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _adminAnnouncements = general;
        _departmentAnnouncements = department;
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

  bool get _isProfileIncomplete =>
      _profile['student_profile_incomplete'] == true;

  Future<void> _openCompleteProfile() async {
    final saved = await Navigator.pushNamed(
      context,
      AppConstants.completeStudentProfile,
      arguments: _profile,
    );
    if (saved == true) await _loadDashboardData();
  }

  Widget _buildIncompleteProfileBanner() {
    if (!_isProfileIncomplete) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Complete your department and level to see personalized updates.',
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: _openCompleteProfile,
            child: const Text('Complete'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    final rawLevel = _profile['level']?.toString() ??
        MatricUtils.levelFromMatric(_profile['matric_no']?.toString());
    final levelDisplay = MatricUtils.formatLevelDisplay(rawLevel);
    final semester =
        _profile['semester']?.toString() ?? MatricUtils.currentSemester();
    final name = _profile['username']?.toString() ?? 'Student name';
    final email = _profile['email']?.toString() ?? 'student@smartuni.edu';
    final rawDepartment = _profile['department']?.toString() ?? '';
    final department =
        rawDepartment.isEmpty ? 'No department' : rawDepartment;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.cardSurface,
        borderRadius: BorderRadius.circular(24),
        border: context.isDarkMode
            ? Border.all(color: Theme.of(context).dividerColor)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: context.isDarkMode ? 0.2 : 0.04,
            ),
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
                'Student info',
                style: AppTextStyles.body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.primaryText,
                ),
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
                  levelDisplay,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            name,
            style: AppTextStyles.heading.copyWith(
              fontSize: 24,
              color: context.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            email,
            style: AppTextStyles.body.copyWith(color: context.secondaryText),
          ),
          const SizedBox(height: 4),
          Text(
            department,
            style: AppTextStyles.body.copyWith(color: context.secondaryText),
          ),
          const SizedBox(height: 4),
          Text(
            semester,
            style: AppTextStyles.caption.copyWith(color: context.secondaryText),
          ),
        ],
      ),
    );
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
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Read announcement: $title')),
                          );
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
          onTap: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(title),
                content: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        department,
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        level,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item['content']?.toString() ?? '',
                        style: AppTextStyles.body,
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          },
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
      extendBody: true,
      backgroundColor: context.pageBackground,
      body: SafeArea(
        bottom: false,
        child: ThemedPageBackground(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stackQuote = constraints.maxWidth < 520;
                    final headerLeft = Row(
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
                                style: AppTextStyles.heading.copyWith(
                                  fontSize: 22,
                                  color: context.primaryText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                location,
                                style: AppTextStyles.body.copyWith(
                                  color: context.secondaryText,
                                ),
                              ),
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
                        if (!stackQuote) ...[
                          const SizedBox(width: 12),
                          ProfileQuoteBox(
                            quote: _profile['bio_quote']?.toString(),
                            onUpdated: _loadDashboardData,
                            compact: true,
                          ),
                        ],
                      ],
                    );

                    if (stackQuote) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          headerLeft,
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: ProfileQuoteBox(
                              quote: _profile['bio_quote']?.toString(),
                              onUpdated: _loadDashboardData,
                            ),
                          ),
                        ],
                      );
                    }
                    return headerLeft;
                  },
                ),
                const SizedBox(height: 24),
                _buildIncompleteProfileBanner(),
                _buildInfoCard(),
                const SizedBox(height: 20),
                SocialCountSlider(
                  count: SocialRank.parseCount(_profile['social_count']),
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
                  'Department update',
                  style: AppTextStyles.subheading.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 18),
                _buildDepartmentUpdates(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }
}