import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_text_styles.dart';
import '../../services/api_client.dart';
import '../../services/auth_service.dart';
import '../../utils/image_utils.dart';
import '../../widgets/cinematic_message_dialog.dart';
class StaffMessageScreen extends StatefulWidget {
  const StaffMessageScreen({super.key});

  @override
  State<StaffMessageScreen> createState() => _StaffMessageScreenState();
}

class _StaffMessageScreenState extends State<StaffMessageScreen> {
  String _subRole = '';
  List<String> _departments = [];
  String? _selectedDepartment;
  String? _selectedLevel;
  List<dynamic> _sentHistory = [];
  List<dynamic> _generalMessages = [];
  bool _loading = false;
  bool _argsApplied = false;
  bool _recipientLocked = false;

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  Uint8List? _coverImageBytes;
  String? _coverImageBase64;
  static const List<String> _levels = [
    'All Levels',
    '100 Level',
    '200 Level',
    '300 Level',
    '400 Level',
    '500 Level',
  ];

  // Navigation arguments
  String _messageType = 'department'; // 'general' or 'department'
  String? _preSelectedDepartment;
  String? _preSelectedLevel;

  @override
  void initState() {
    super.initState();
    _loadStaffData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argsApplied) return;
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args == null) {
      _argsApplied = true;
      return;
    }
    setState(() {
      _messageType = args['messageType']?.toString() ?? 'department';
      _preSelectedDepartment = args['department']?.toString();
      _preSelectedLevel = args['level']?.toString();
      _recipientLocked = args['lockRecipient'] == true;
      if (_preSelectedDepartment != null) {
        _selectedDepartment = _preSelectedDepartment;
      }
      if (_preSelectedLevel != null) {
        _selectedLevel = _preSelectedLevel;
      }
      _argsApplied = true;
    });
  }

  void _goToStaffHome() {
    Navigator.pushReplacementNamed(context, AppConstants.staffDashboard);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadStaffData() async {
    final profile = await AuthService.getProfile();
    final subRoleFromPrefs = await AuthService.getSubRole();
    final subRole =
        (profile['sub_role']?.toString() ?? subRoleFromPrefs).trim();
    final isAdmin =
        subRole == 'university_admin' || subRole == 'superadmin';

    List<String> departments = [];
    if (subRole == 'lecturer') {
      if (profile['departments'] is List) {
        for (final dept in profile['departments'] as List) {
          final name = dept.toString().trim();
          if (name.isNotEmpty) departments.add(name);
        }
      }
      final singleDept = profile['department']?.toString().trim() ?? '';
      if (departments.isEmpty && singleDept.isNotEmpty) {
        departments.add(singleDept);
      }
    } else if (isAdmin) {
      try {
        final response = await ApiClient.get('/auth/departments');
        if (response is List) {
          departments = response
              .map((d) => d['department_name']?.toString().trim() ?? '')
              .where((name) => name.isNotEmpty)
              .toList();
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _subRole = subRole;
      _departments = departments;
      if (_selectedDepartment == null && departments.length == 1) {
        _selectedDepartment = departments.first;
      }
    });
    _loadSentHistory();
    _loadGeneralMessages();
  }

  Future<void> _loadSentHistory() async {
    try {
      final response = await ApiClient.get('/staff/messages/history');
      setState(() {
        _sentHistory = response is List ? response : [];
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load history: $e')));
    }
  }

  Future<void> _loadGeneralMessages() async {
    try {
      final response = await ApiClient.get('/staff/messages/received');
      setState(() {
        _generalMessages = response is List ? response : [];
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load messages: $e')));
    }
  }

  void _clearCoverImage() {
    setState(() {
      _coverImageBytes = null;
      _coverImageBase64 = null;
    });
  }

  Future<void> _pickCoverImage() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 80,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _coverImageBytes = bytes;
        _coverImageBase64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick image: $e')),
      );
    }
  }

  Widget _buildCoverImageSection({required bool requiredImage}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          requiredImage ? 'Cover image (required)' : 'Cover image (optional)',
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          requiredImage
              ? 'General messages must include a cover image.'
              : 'Lecturer messages can be sent without an image.',
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: _coverImageBytes != null
              ? Stack(
                  alignment: Alignment.topRight,
                  children: [
                    Image.memory(
                      _coverImageBytes!,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    IconButton(
                      onPressed: _clearCoverImage,
                      icon: const Icon(Icons.close, color: Colors.white),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                      ),
                    ),
                  ],
                )
              : messageCoverPlaceholder(height: 160),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _pickCoverImage,
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(_coverImageBytes == null ? 'Choose image' : 'Change image'),
        ),
      ],
    );
  }

  Future<void> _sendGeneralMessage() async {
    if (_titleController.text.trim().isEmpty ||
        _messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    // Only university_admin and superadmin can send general messages
    if (_subRole != 'university_admin' && _subRole != 'superadmin') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Only university admins and superadmins can send general messages',
          ),
        ),
      );
      return;
    }

    if (_coverImageBase64 == null || _coverImageBase64!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a cover image')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await ApiClient.post('/staff/messages/general', {
        'title': _titleController.text.trim(),
        'content': _messageController.text.trim(),
        'cover_image': _coverImageBase64,
      });
      _titleController.clear();
      _messageController.clear();
      _clearCoverImage();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Message sent successfully')),
      );
      _loadSentHistory();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error sending message: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _sendDepartmentMessage() async {
    if (_selectedDepartment == null ||
        _titleController.text.trim().isEmpty ||
        _messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields and select department'),
        ),
      );
      return;
    }

    // Lecturers can only send to their own departments
    if (_subRole == 'lecturer') {
      if (!_departments.contains(_selectedDepartment)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You are not registered to teach in this department'),
          ),
        );
        return;
      }
    }

    setState(() => _loading = true);
    try {
      final payload = {
        'title': _titleController.text.trim(),
        'content': _messageController.text.trim(),
        'department': _selectedDepartment,
        'level': _selectedLevel ?? 'All Levels',
      };
      if (_coverImageBase64 != null && _coverImageBase64!.isNotEmpty) {
        payload['cover_image'] = _coverImageBase64!;
      }
      await ApiClient.post('/staff/messages/department', payload);
      _titleController.clear();
      _messageController.clear();
      _clearCoverImage();
      setState(() {
        if (_recipientLocked) {
          _selectedDepartment = _preSelectedDepartment;
          _selectedLevel = _preSelectedLevel ?? 'All Levels';
        } else {
          _selectedDepartment = null;
          _selectedLevel = null;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Message sent successfully')),
      );
      _loadSentHistory();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error sending message: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Widget _buildSendGeneralMessage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Send General Message', style: AppTextStyles.subheading),
          const SizedBox(height: 8),
          Text(
            'This message will be delivered to all students and staff',
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _messageController,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Message',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 18),
          _buildCoverImageSection(requiredImage: true),
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _loading ? null : _sendGeneralMessage,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: _loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Send General Message'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipientChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          Expanded(child: Text(value, style: AppTextStyles.body)),
        ],
      ),
    );
  }

  Widget _buildSendDepartmentMessage() {
    final isLecturer = _subRole == 'lecturer';
    final showLockedRecipient = isLecturer && _recipientLocked;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Send Department Message', style: AppTextStyles.subheading),
          const SizedBox(height: 8),
          Text(
            isLecturer
                ? 'Message will be delivered to students in your selected department and level'
                : 'Select the department and level to receive this message',
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),

          if (showLockedRecipient) ...[
            _buildRecipientChip('Department', _selectedDepartment ?? ''),
            const SizedBox(height: 12),
            _buildRecipientChip(
              'Level',
              _selectedLevel ?? 'All Levels',
            ),
            const SizedBox(height: 16),
          ] else ...[
            Text(
              'Select Department',
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            if (isLecturer && _departments.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'No departments assigned. Contact admin to be assigned to departments.',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              )
            else
              DropdownButtonFormField<String>(
                initialValue: _selectedDepartment,
                hint: const Text('Select Department'),
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: _departments
                    .map(
                      (dept) => DropdownMenuItem(
                        value: dept,
                        child: Text(dept),
                      ),
                    )
                    .toList(),
                onChanged: isLecturer
                    ? (value) {
                        if (value == null || !_departments.contains(value)) {
                          return;
                        }
                        setState(() {
                          _selectedDepartment = value;
                          _selectedLevel = 'All Levels';
                        });
                      }
                    : (value) {
                        setState(() {
                          _selectedDepartment = value;
                          _selectedLevel = 'All Levels';
                        });
                      },
              ),
            const SizedBox(height: 16),
            Text(
              'Select Level',
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedLevel ?? 'All Levels',
              hint: const Text('Select Level'),
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: _levels
                  .map(
                    (level) =>
                        DropdownMenuItem(value: level, child: Text(level)),
                  )
                  .toList(),
              onChanged: _selectedDepartment == null
                  ? null
                  : (value) => setState(() => _selectedLevel = value),
            ),
            const SizedBox(height: 16),
          ],

          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _messageController,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Message',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 18),
          _buildCoverImageSection(requiredImage: false),
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _loading ? null : _sendDepartmentMessage,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: _loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Send Message'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSentHistory() {
    if (_sentHistory.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('No sent messages yet', style: AppTextStyles.body),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _sentHistory.length,
      itemBuilder: (context, index) {
        final message = _sentHistory[index] as Map<String, dynamic>;
        final isGeneral =
            message['target_role'] == 'all' ||
            message['target_department'] == null;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isGeneral ? Colors.blue : Colors.green),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message['title']?.toString() ?? 'No title',
                style: AppTextStyles.subheading.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                isGeneral
                    ? 'General Message'
                    : 'Department: ${message['target_department'] ?? 'N/A'} - ${message['target_level'] ?? 'All Levels'}',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message['created_at']?.toString() ?? '',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGeneralMessages() {
    if (_generalMessages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No general messages received',
            style: AppTextStyles.body,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _generalMessages.length,
      itemBuilder: (context, index) {
        final message = _generalMessages[index] as Map<String, dynamic>;
        return InkWell(
          onTap: () => showMessageFromAnnouncement(context, message),
          borderRadius: BorderRadius.circular(12),
          child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message['title']?.toString() ?? 'No title',
                style: AppTextStyles.subheading.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                message['content']?.toString() ?? '',
                style: AppTextStyles.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                message['created_at']?.toString() ?? '',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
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
    final isAdmin =
        _subRole == 'university_admin' || _subRole == 'superadmin';
    final initialTab = _messageType == 'department'
        ? (isAdmin ? 1 : 0)
        : 0;

    return DefaultTabController(
      length: isAdmin ? 4 : 3,
      initialIndex: initialTab,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _goToStaffHome,
          ),
          title: const Text('Staff Messages'),
          bottom: TabBar(
            isScrollable: true,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: [
              if (isAdmin) const Tab(text: 'Send General Message'),
              const Tab(text: 'Send Department Message'),
              const Tab(text: 'Sent History'),
              const Tab(text: 'General Messages'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            if (isAdmin) _buildSendGeneralMessage(),
            _buildSendDepartmentMessage(),
            _buildSentHistory(),
            _buildGeneralMessages(),
          ],
        ),
      ),
    );
  }
}
