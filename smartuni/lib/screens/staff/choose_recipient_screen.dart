import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../constants/app_constants.dart';
import '../../services/auth_service.dart';

class ChooseRecipientScreen extends StatefulWidget {
  const ChooseRecipientScreen({super.key});

  @override
  State<ChooseRecipientScreen> createState() => _ChooseRecipientScreenState();
}

class _ChooseRecipientScreenState extends State<ChooseRecipientScreen> {
  bool _loading = true;
  String _subRole = '';
  List<String> _departments = [];
  final Map<String, String> _levelByDepartment = {};

  static const List<String> _levels = [
    'All Levels',
    '100 Level',
    '200 Level',
    '300 Level',
    '400 Level',
    '500 Level',
  ];

  @override
  void initState() {
    super.initState();
    _loadStaffData();
  }

  void _goToStaffHome() {
    Navigator.pushReplacementNamed(context, AppConstants.staffDashboard);
  }

  Future<void> _loadStaffData() async {
    try {
      final profile = await AuthService.getProfile();
      final subRoleFromPrefs = await AuthService.getSubRole();
      final subRole =
          (profile['sub_role']?.toString() ?? subRoleFromPrefs).trim();

      final departments = <String>[];
      if (profile['departments'] is List) {
        for (final dept in profile['departments'] as List) {
          final name = dept.toString().trim();
          if (name.isNotEmpty) {
            departments.add(name);
          }
        }
      }
      final singleDept = profile['department']?.toString().trim() ?? '';
      if (departments.isEmpty && singleDept.isNotEmpty) {
        departments.add(singleDept);
      }

      _levelByDepartment.clear();
      for (final dept in departments) {
        _levelByDepartment[dept] = 'All Levels';
      }

      if (!mounted) return;
      setState(() {
        _subRole = subRole;
        _departments = departments;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load profile: $e')),
      );
    }
  }

  bool get _isAdmin =>
      _subRole == 'university_admin' || _subRole == 'superadmin';

  bool get _isLecturer => _subRole == 'lecturer';

  void _navigateToDepartmentMessage(String department) {
    final level = _levelByDepartment[department] ?? 'All Levels';

    Navigator.of(context).pushNamed(
      AppConstants.staffMessages,
      arguments: {
        'messageType': 'department',
        'department': department,
        'level': level,
        'lockRecipient': true,
      },
    );
  }

  void _showGeneralMessageRestricted() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Only university admins and superadmins can send general messages',
        ),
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _goToStaffHome,
        ),
        title: const Text('Send Message'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Choose Recipient', style: AppTextStyles.subheading),
                  const SizedBox(height: 8),
                  Text(
                    'Select who will receive your message',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_isAdmin) ..._buildAdminOptions(),
                  if (_isLecturer) ..._buildLecturerOptions(),
                  if (!_isAdmin && !_isLecturer) ..._buildDefaultOptions(),
                ],
              ),
            ),
    );
  }

  List<Widget> _buildAdminOptions() {
    return [
      _buildOptionCard(
        title: 'General Message',
        subtitle: 'Send to all students and staff',
        icon: Icons.group_outlined,
        onTap: () => Navigator.of(context).pushNamed(
          AppConstants.staffMessages,
          arguments: {'messageType': 'general'},
        ),
      ),
      const SizedBox(height: 16),
      _buildOptionCard(
        title: 'Department Message',
        subtitle: 'Send to a specific department and level',
        icon: Icons.business,
        onTap: () => Navigator.of(context).pushNamed(
          AppConstants.staffMessages,
          arguments: {'messageType': 'department'},
        ),
      ),
    ];
  }

  List<Widget> _buildLecturerOptions() {
    return [
      _buildDisabledOptionCard(
        title: 'General Message',
        subtitle: 'Not available — only university admins can send to everyone',
        icon: Icons.lock_outline,
      ),
      const SizedBox(height: 16),
      Text(
        'Your Departments',
        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      Text(
        'Choose a department you are registered under, then select the student level',
        style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
      ),
      const SizedBox(height: 16),
      if (_departments.isEmpty)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            'No departments assigned to your account. '
            'Contact your university admin to be registered under department(s).',
            style: AppTextStyles.body.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        )
      else
        ..._departments.map(_buildLecturerDepartmentCard),
    ];
  }

  Widget _buildLecturerDepartmentCard(String department) {
    final level = _levelByDepartment[department] ?? 'All Levels';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.business,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  department,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Student Level',
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: level,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Choose a level',
            ),
            items: _levels
                .map(
                  (lvl) => DropdownMenuItem(value: lvl, child: Text(lvl)),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => _levelByDepartment[department] = value);
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: () => _navigateToDepartmentMessage(department),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Continue to Compose'),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDefaultOptions() {
    return [
      _buildOptionCard(
        title: 'Department Message',
        subtitle: 'Send to a specific department and level',
        icon: Icons.business,
        onTap: () => Navigator.of(context).pushNamed(
          AppConstants.staffMessages,
          arguments: {'messageType': 'department'},
        ),
      ),
    ];
  }

  Widget _buildOptionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: AppTextStyles.caption),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildDisabledOptionCard({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return GestureDetector(
      onTap: _showGeneralMessageRestricted,
      child: Opacity(
        opacity: 0.55,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.textSecondary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.textSecondary, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: AppTextStyles.caption),
                  ],
                ),
              ),
              const Icon(Icons.block, color: AppColors.textSecondary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
