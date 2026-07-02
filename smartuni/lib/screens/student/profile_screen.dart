import 'dart:convert';

import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/auth_service.dart';
import '../../utils/app_theme_extensions.dart';
import '../../utils/matric_utils.dart';
import '../../utils/role_utils.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/bottom_nav_bar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loading = true;
  String _error = '';
  Map<String, dynamic> _profile = {};
  int _navigationIndex = 3;
  String _role = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      final isLoggedIn = await AuthService.isLoggedIn();
      if (!isLoggedIn) {
        throw Exception('Unable to load profile. Please log in again.');
      }

      final profile = await AuthService.getProfile();
      final role = await AuthService.getUserRole();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _role = role.toLowerCase();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  bool get _isStaff => _role == 'staff' || _role == 'admin';
  bool get _isVendor => _role == 'vendor';
  bool get _isStudent => !_isStaff && !_isVendor;
  bool get _isStudentProfileIncomplete =>
      _isStudent && _profile['student_profile_incomplete'] == true;

  bool get _isCampusAdmin => isCampusAdmin(
        role: _role,
        subRole: _profile['sub_role']?.toString(),
      );

  bool get _isSuperAdmin => isSuperAdmin(
        role: _role,
        subRole: _profile['sub_role']?.toString(),
      );

  Future<void> _openCompleteProfile() async {
    final saved = await Navigator.pushNamed(
      context,
      AppConstants.completeStudentProfile,
      arguments: _profile,
    );
    if (saved == true) await _loadProfile();
  }

  Widget _buildIncompleteProfileBanner() {
    if (!_isStudentProfileIncomplete) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Your department and level are missing.',
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            'Complete your academic details to receive department announcements.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _openCompleteProfile,
              child: const Text('Complete now'),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateTo(int index) {
    if (index == _navigationIndex) return;
    setState(() => _navigationIndex = index);

    if (index == 0) {
      if (_isStaff) {
        Navigator.pushReplacementNamed(context, AppConstants.staffDashboard);
      } else if (_isVendor) {
        Navigator.pushReplacementNamed(context, AppConstants.vendorDashboard);
      } else {
        Navigator.pushReplacementNamed(context, AppConstants.studentDashboard);
      }
      return;
    }
    if (index == 1) {
      if (_isStaff) {
        Navigator.pushReplacementNamed(context, AppConstants.chooseRecipient);
      } else if (_isVendor) {
        Navigator.pushReplacementNamed(context, AppConstants.vendorScanBalance);
      } else {
        Navigator.pushReplacementNamed(context, AppConstants.studentFeeding);
      }
      return;
    }
    if (index == 2) {
      if (_isVendor) {
        Navigator.pushReplacementNamed(
          context,
          AppConstants.studentAnnouncements,
        );
      } else {
        Navigator.pushReplacementNamed(
          context,
          AppConstants.studentAnnouncements,
        );
      }
    }
  }

  String _formatSubRole(String? subRole) {
    switch (subRole) {
      case 'university_admin':
        return 'University Admin';
      case 'superadmin':
        return 'Superadmin';
      case 'lecturer':
        return 'Lecturer';
      default:
        return subRole?.replaceAll('_', ' ') ?? 'Staff';
    }
  }

  String _displayDepartment() {
    if (_isVendor) {
      return _profile['business_name']?.toString() ?? 'Vendor';
    }
    final dept = _profile['department']?.toString() ?? '';
    if (dept.isNotEmpty) return dept;
    if (_profile['departments'] is List &&
        (_profile['departments'] as List).isNotEmpty) {
      return (_profile['departments'] as List).join(', ');
    }
    return _isStaff ? 'No department assigned' : 'No department';
  }

  List<({String label, String value})> _statBoxes() {
    final balance = _profile['wallet_balance'];
    final credit = balance == null
        ? '—'
        : (balance is num
              ? balance % 1 == 0
                    ? balance.toInt().toString()
                    : balance.toStringAsFixed(2)
              : balance.toString());

    if (_isStudent) {
      final level = _profile['level']?.toString() ??
          MatricUtils.levelFromMatric(_profile['matric_no']?.toString());
      final semester = _profile['semester']?.toString() ?? MatricUtils.currentSemester();
      return [
        (label: 'Level', value: MatricUtils.formatLevelDisplay(level)),
        (label: 'Semester', value: semester),
        (label: 'Credit', value: credit),
      ];
    }

    if (_isStaff) {
      final subRole = _formatSubRole(_profile['sub_role']?.toString());
      final deptCount = _profile['departments'] is List
          ? (_profile['departments'] as List).length.toString()
          : (_profile['department']?.toString().isNotEmpty == true ? '1' : '0');
      if (_isCampusAdmin) {
        return [
          (label: 'Role', value: subRole),
          (label: 'Dept(s)', value: deptCount),
        ];
      }
      return [
        (label: 'Role', value: subRole),
        (label: 'Dept(s)', value: deptCount),
        (label: 'Credit', value: credit),
      ];
    }

    return [
      (label: 'Role', value: 'Vendor'),
      (label: 'Balance', value: credit),
      (
        label: 'Contact',
        value: _profile['contact_info']?.toString() ?? '—',
      ),
    ];
  }

  Widget? _profileImageWidget() {
    final raw = _profile['profile_image']?.toString() ?? '';
    if (raw.isEmpty) return null;

    try {
      String base64Data = raw;
      if (raw.contains(',')) {
        base64Data = raw.split(',').last;
      }
      final bytes = base64Decode(base64Data);
      return ClipOval(
        child: Image.memory(
          bytes,
          width: 88,
          height: 88,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 44),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Widget _buildStatBox(String label, String value) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: context.statBoxColor,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: context.isDarkMode ? 0.2 : 0.08),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                color: context.secondaryText,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTextStyles.body.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: context.primaryText,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: context.menuTileColor,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: context.iconBoxColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor ?? context.primaryText,
                    size: 22,
                  ),
                ),
                const Spacer(),
                Text(
                  label,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w500,
                    color: context.primaryText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature — coming soon')),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showGlassDialog<bool>(
      context: context,
      title: const Text('Logout'),
      content: const Text('Are you sure you want to logout?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: const Text('Logout'),
        ),
      ],
    );

    if (confirmed == true) {
      await AuthService.logout();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppConstants.login,
        (route) => false,
      );
    }
  }

  void _openEditProfile() {
    if (_isStudent) {
      if (_isStudentProfileIncomplete) {
        _openCompleteProfile();
        return;
      }
      Navigator.pushNamed(
        context,
        AppConstants.editProfile,
        arguments: _profile.map(
          (key, value) => MapEntry(key, value?.toString() ?? ''),
        ),
      );
    } else {
      _showComingSoon('Edit profile');
    }
  }

  void _openQr() {
    if (_isVendor) {
      Navigator.pushNamed(context, AppConstants.vendorQr);
    } else if (_isStudent) {
      Navigator.pushNamed(context, AppConstants.socialCard)
          .then((_) => _loadProfile());
    } else {
      Navigator.pushNamed(context, AppConstants.studentQrScan);
    }
  }

  Future<void> _openSettings() async {
    await Navigator.pushNamed(
      context,
      AppConstants.settings,
      arguments: _profile,
    );
    await _loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    final name =
        _profile['username']?.toString() ??
        _profile['name']?.toString() ??
        'User';
    final email = _profile['email']?.toString() ?? '';
    final department = _displayDepartment();
    final stats = _statBoxes();
    final imageWidget = _profileImageWidget();

    return Scaffold(
      extendBody: true,
      backgroundColor: context.profileBackdrop,
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: const AssetImage('images/app background pattern 1.png'),
              fit: BoxFit.cover,
              opacity: context.patternOpacity,
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.menu, color: context.primaryText),
                      onPressed: () => _showComingSoon('Menu'),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(Icons.edit_outlined, color: context.primaryText),
                      onPressed: _openEditProfile,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadProfile,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_loading)
                          const Padding(
                            padding: EdgeInsets.all(48),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_error.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.error.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _error,
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          )
                        else ...[
                          _buildIncompleteProfileBanner(),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: context.cardSurface,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: context.isDarkMode ? 0.25 : 0.06,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 88,
                                      height: 88,
                                      decoration: BoxDecoration(
                                        color: context.isDarkMode
                                            ? const Color(0xFF455A64)
                                            : const Color(0xFFB0BEC5),
                                        shape: BoxShape.circle,
                                      ),
                                      child: imageWidget ??
                                          const Icon(
                                            Icons.person,
                                            size: 44,
                                            color: Colors.white,
                                          ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: AppTextStyles.heading.copyWith(
                                              fontSize: 20,
                                              color: context.primaryText,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            email,
                                            style: AppTextStyles.caption.copyWith(
                                              fontSize: 12,
                                              color: context.secondaryText,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            department,
                                            style: AppTextStyles.body.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: context.primaryText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: stats
                                      .map(
                                        (stat) => _buildStatBox(
                                          stat.label,
                                          stat.value,
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (_isSuperAdmin)
                            _buildMenuItem(
                              icon: Icons.admin_panel_settings_outlined,
                              label: 'Permissions & Users',
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppConstants.superadminManagement,
                              ),
                            ),
                          _buildMenuItem(
                            icon: Icons.settings_outlined,
                            label: 'Settings',
                            onTap: _openSettings,
                          ),
                          if (_isStudent)
                            _buildMenuItem(
                              icon: Icons.restaurant_outlined,
                              label: 'Portion',
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppConstants.studentFeeding,
                              ),
                            ),
                          _buildMenuItem(
                            icon: Icons.lock_outline,
                            label: 'Terms and Privacy',
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppConstants.termsPrivacy,
                            ),
                          ),
                          _buildMenuItem(
                            icon: Icons.star_outline,
                            label: 'Theme',
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppConstants.themeSettings,
                            ),
                          ),
                          _buildMenuItem(
                            icon: Icons.logout,
                            label: 'Log out',
                            onTap: _confirmLogout,
                          ),
                          _buildMenuItem(
                            icon: Icons.lock_reset_outlined,
                            label: 'Change Password',
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppConstants.changePassword,
                            ),
                          ),
                          _buildMenuItem(
                            icon: Icons.upload_file_outlined,
                            label: 'Upload File',
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppConstants.uploadFile,
                            ),
                          ),
                          _buildMenuItem(
                            icon: Icons.description_outlined,
                            label: 'File',
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppConstants.savedFiles,
                            ),
                          ),
                          if (!_isCampusAdmin)
                            _buildMenuItem(
                              icon: Icons.qr_code_scanner,
                              label: 'QR code',
                              onTap: _openQr,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _navigationIndex,
        onTap: _navigateTo,
      ),
    );
  }
}
