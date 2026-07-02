import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/auth_service.dart';
import '../../services/api_client.dart';
import '../../utils/matric_utils.dart';
import '../../widgets/matric_number_fields.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _withdrawalPinController =
      TextEditingController();
  final TextEditingController _confirmWithdrawalPinController =
      TextEditingController();
  final TextEditingController _businessNameController = TextEditingController();
  final TextEditingController _contactInfoController = TextEditingController();
  String _selectedRole = '';
  String _selectedStaffRole = '';
  String _selectedGender = '';
  String _selectedFaculty = '';
  String _selectedDepartment = '';
  List<String> _selectedDepartments = []; // For multiple department selection
  String _matricNumber = '';
  String _computedLevel = '100';
  DateTime? _selectedDOB;
  Uint8List? _profileImageBytes;
  int _currentStep = 0;
  bool _loading = false;

  // Faculty and Department data
  List<dynamic> _faculties = [];
  List<dynamic> _departments = [];
  bool _loadingFaculties = true;
  bool _loadingDepartments = false;
  String _facultiesError = '';

  static const List<String> staffSubRoles = [
    'University Admin',
    'Lecturer',
  ];
  static const List<String> genders = ['Male', 'Female', 'Other'];

  @override
  void initState() {
    super.initState();
    _fetchFaculties();
  }

  Future<void> _fetchFaculties() async {
    setState(() {
      _loadingFaculties = true;
      _facultiesError = '';
    });
    try {
      final response = await ApiClient.get('/auth/faculties');
      if (!mounted) return;
      setState(() {
        _faculties = response is List ? response : [];
        _loadingFaculties = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _facultiesError = e.toString();
        _loadingFaculties = false;
      });
    }
  }

  int _facultyIdFromName(String facultyName) {
    for (final faculty in _faculties) {
      if (faculty['faculty_name']?.toString() == facultyName) {
        final id = faculty['faculty_id'];
        if (id is int) return id;
        return int.tryParse(id.toString()) ?? 0;
      }
    }
    return 0;
  }

  Future<void> _fetchDepartments(int facultyId) async {
    if (facultyId <= 0) {
      setState(() => _departments = []);
      return;
    }
    setState(() {
      _loadingDepartments = true;
      _departments = [];
    });
    try {
      final response = await ApiClient.get(
        '/auth/departments?faculty_id=$facultyId',
      );
      if (!mounted) return;
      setState(() {
        _departments = response is List ? response : [];
        _loadingDepartments = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingDepartments = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load departments: $e')),
      );
    }
  }

  void _onFacultySelected(String? value) {
    if (value == null) return;
    final facultyId = _facultyIdFromName(value);
    setState(() {
      _selectedFaculty = value;
      _selectedDepartment = '';
      _selectedDepartments = [];
    });
    _fetchDepartments(facultyId);
  }

  Widget _buildFacultiesErrorBanner() {
    if (_facultiesError.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Could not load faculties. Check your connection and try again.',
            style: AppTextStyles.caption.copyWith(color: AppColors.error),
          ),
          TextButton(onPressed: _fetchFaculties, child: const Text('Retry')),
        ],
      ),
    );
  }

  Widget _buildFacultyDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedFaculty.isEmpty ? null : _selectedFaculty,
      decoration: InputDecoration(
        labelText: 'Faculty',
        suffixIcon: _loadingFaculties
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : null,
      ),
      hint: Text(
        _loadingFaculties ? 'Loading faculties...' : 'Select your faculty',
      ),
      isExpanded: true,
      items: _faculties
          .map(
            (faculty) => DropdownMenuItem<String>(
              value: faculty['faculty_name'].toString(),
              child: Text(
                faculty['faculty_name'].toString(),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: _loadingFaculties || _faculties.isEmpty
          ? null
          : _onFacultySelected,
    );
  }

  Widget _buildStudentDepartmentDropdown() {
    final enabled =
        _selectedFaculty.isNotEmpty && !_loadingDepartments && _departments.isNotEmpty;

    return DropdownButtonFormField<String>(
      initialValue: _selectedDepartment.isEmpty ? null : _selectedDepartment,
      decoration: InputDecoration(
        labelText: 'Department',
        suffixIcon: _loadingDepartments
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : null,
      ),
      hint: Text(
        _selectedFaculty.isEmpty
            ? 'Select a faculty first'
            : _loadingDepartments
            ? 'Loading departments...'
            : _departments.isEmpty
            ? 'No departments for this faculty'
            : 'Select your department',
      ),
      isExpanded: true,
      items: _departments
          .map(
            (dept) => DropdownMenuItem<String>(
              value: dept['department_name'].toString(),
              child: Text(
                dept['department_name'].toString(),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: enabled
          ? (value) {
              if (value != null) {
                setState(() => _selectedDepartment = value);
              }
            }
          : null,
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 75,
      );
      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();
      if (!mounted) return;
      setState(() {
        _profileImageBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick image: $e')),
      );
    }
  }

  void _showImageSourceOptions() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Profile picture',
                style: AppTextStyles.subheading.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 8),
              Text(
                'Take a photo or choose one from your gallery',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: AppColors.primary),
                title: const Text('Take picture with camera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: AppColors.primary),
                title: const Text('Choose from gallery / files'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (_profileImageBytes != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: AppColors.error),
                  title: const Text('Remove photo'),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _profileImageBytes = null;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfilePhotoPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Profile picture',
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          _selectedRole == 'student'
              ? 'Required — upload a clear photo of yourself'
              : 'Upload a profile photo',
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: GestureDetector(
            onTap: _showImageSourceOptions,
            child: CircleAvatar(
              radius: 56,
              backgroundColor: AppColors.card,
              backgroundImage: _profileImageBytes != null
                  ? MemoryImage(_profileImageBytes!)
                  : null,
              child: _profileImageBytes == null
                  ? Icon(Icons.person, size: 48, color: AppColors.primary)
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Camera'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Gallery'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _departmentController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _withdrawalPinController.dispose();
    _confirmWithdrawalPinController.dispose();
    _businessNameController.dispose();
    _contactInfoController.dispose();
    super.dispose();
  }

  bool _validateStep() {
    if (_currentStep == 0) {
      return _selectedRole.isNotEmpty;
    }
    if (_currentStep == 1) {
      final hasPhoto = _profileImageBytes != null;
      return _fullNameController.text.trim().isNotEmpty &&
          _emailController.text.trim().contains('@') &&
          _contactInfoController.text.trim().isNotEmpty &&
          _selectedGender.isNotEmpty &&
          _selectedDOB != null &&
          hasPhoto;
    }
    if (_currentStep == 2) {
      if (_selectedRole == 'student') {
        return MatricUtils.isValidMatric(_matricNumber) &&
            _selectedFaculty.isNotEmpty &&
            _selectedDepartment.isNotEmpty;
      }
      if (_selectedRole == 'vendor') {
        return _businessNameController.text.trim().isNotEmpty;
      }
      if (_selectedRole == 'staff') {
        if (_selectedStaffRole.isEmpty) return false;
        if (_selectedStaffRole == 'Lecturer') {
          return _selectedFaculty.isNotEmpty && _selectedDepartments.isNotEmpty;
        }
        return true;
      }
      return false;
    }
    if (_currentStep == 3) {
      final passwordOk = _passwordController.text.isNotEmpty &&
          _passwordController.text.length >= 6 &&
          _passwordController.text == _confirmPasswordController.text;
      if (_selectedRole == 'vendor') {
        final pin = _withdrawalPinController.text.trim();
        final confirmPin = _confirmWithdrawalPinController.text.trim();
        return passwordOk &&
            pin.length == 4 &&
            confirmPin.length == 4 &&
            pin == confirmPin;
      }
      return passwordOk;
    }
    return true;
  }

  void _nextStep() {
    if (!_validateStep()) {
      String message = 'Please complete the current step correctly.';
      if (_currentStep == 1 && _profileImageBytes == null) {
        message = 'Please add a profile picture using camera or gallery.';
      } else if (_currentStep == 2 &&
          _selectedRole == 'student' &&
          !MatricUtils.isValidMatric(_matricNumber)) {
        message =
            'Enter your full matric: LCU prefix, UG/PG, year of entry, and 5-digit ID.';
      } else if (_currentStep == 3 && _selectedRole == 'vendor') {
        message =
            'Set a 4-digit withdrawal PIN and matching login password.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      return;
    }

    if (_currentStep < 3) {
      if (_currentStep == 1 && _faculties.isEmpty && !_loadingFaculties) {
        _fetchFaculties();
      }
      setState(() => _currentStep += 1);
      return;
    }

    _submitRegistration();
  }

  String _mapStaffRole(String role) {
    switch (role) {
      case 'University Admin':
        return 'university_admin';
      case 'Superadmin':
        return 'superadmin';
      case 'Lecturer':
        return 'lecturer';
      default:
        return 'university_admin';
    }
  }

  Future<void> _submitRegistration() async {
    setState(() => _loading = true);

    try {
      // Convert image bytes to base64 if available
      String? profileImageBase64;
      if (_profileImageBytes != null) {
        profileImageBase64 =
            'data:image/jpeg;base64,${base64Encode(_profileImageBytes!)}';
      }

      final data = {
        'role': _selectedRole,
        'name': _fullNameController.text.trim(),
        'email': _emailController.text.trim(),
        'password': _passwordController.text,
        'contact_info': _contactInfoController.text.trim(),
        'gender': _selectedGender.toLowerCase(),
        'date_of_birth': _selectedDOB != null
            ? '${_selectedDOB!.year}-${_selectedDOB!.month.toString().padLeft(2, '0')}-${_selectedDOB!.day.toString().padLeft(2, '0')}'
            : null,
        'profile_image': profileImageBase64,
        'faculty': _selectedFaculty,
        'department': _selectedDepartment,
        'departments':
            _selectedDepartments, // Send multiple departments for lecturers
        'matricNumber': _matricNumber,
        'level': _computedLevel,
        'business_name': _businessNameController.text.trim(),
        'withdrawal_pin': _withdrawalPinController.text.trim(),
        'sub_role': _selectedRole == 'staff'
            ? _mapStaffRole(_selectedStaffRole)
            : '',
      };
      final response = await AuthService.register(data);
      final pending = response['pending'] == true;
      final token = response['token']?.toString() ?? '';
      final role = response['role']?.toString() ?? _selectedRole;
      final userId =
          response['userId']?.toString() ?? response['id']?.toString() ?? '';
      if (!pending && token.isNotEmpty) {
        await AuthService.saveUserData(token, role, userId);
      }

      if (!mounted) return;
      if (pending || (_selectedRole != 'student' && token.isEmpty)) {
        Navigator.pushReplacementNamed(
          context,
          AppConstants.registrationPending,
          arguments: {
            'name': _fullNameController.text.trim(),
            'role': _selectedRole,
            'staffRole': _selectedStaffRole,
          },
        );
        return;
      }
      Navigator.pushReplacementNamed(
        context,
        AppConstants.signupSuccess,
        arguments: {
          'name': _fullNameController.text.trim(),
          'role': _selectedRole,
        },
      );
    } catch (error) {
      if (!mounted) return;
      final message = error.toString();
      final isMatricConflict = message.toLowerCase().contains('matric number');
      final isEmailConflict = message.toLowerCase().contains('email is already');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 5),
        ),
      );

      if (isMatricConflict) {
        setState(() => _currentStep = 2);
      } else if (isEmailConflict) {
        setState(() => _currentStep = 1);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Widget _buildStepIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        4,
        (index) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            height: 6,
            decoration: BoxDecoration(
              color: index <= _currentStep
                  ? AppColors.primary
                  : AppColors.border,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleCard(String role, String title, String subtitle, IconData icon) {
    final selected = _selectedRole == role;
    return GestureDetector(
      onTap: () => setState(() {
        _selectedRole = role;
        _selectedStaffRole = '';
        _selectedFaculty = '';
        _selectedDepartment = '';
        _selectedDepartments = [];
        _departments = [];
        _matricNumber = '';
        _computedLevel = '100';
      }),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: AppColors.primary.withOpacity(0.15),
                blurRadius: 18,
                offset: const Offset(0, 12),
              ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: AppColors.primary.withOpacity(0.12),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(height: 18),
            Text(title, style: AppTextStyles.subheading.copyWith(fontSize: 18)),
            const SizedBox(height: 8),
            Text(subtitle, style: AppTextStyles.body),
          ],
        ),
      ),
    );
  }

  Widget _buildDepartmentSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Select Departments',
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        if (_departments.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              _selectedFaculty.isEmpty
                  ? 'Select a faculty first to see its departments.'
                  : _loadingDepartments
                  ? 'Loading departments...'
                  : 'No departments available for this faculty.',
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          // Multi-select dropdown using checkboxes
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              children: _departments.map((dept) {
                final deptName = dept['department_name'].toString();
                final isSelected = _selectedDepartments.contains(deptName);
                return CheckboxListTile(
                  title: Text(deptName),
                  value: isSelected,
                  onChanged: (checked) {
                    setState(() {
                      if (checked == true) {
                        _selectedDepartments.add(deptName);
                      } else {
                        _selectedDepartments.remove(deptName);
                      }
                    });
                  },
                  activeColor: AppColors.primary,
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _stepContent() {
    switch (_currentStep) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Join SmartUni', style: AppTextStyles.heading),
            const SizedBox(height: 10),
            Text('Select your account type', style: AppTextStyles.body),
            const SizedBox(height: 24),
            _roleCard(
              'student',
              'Student',
              'Access courses, wallet & more',
              Icons.school,
            ),
            const SizedBox(height: 16),
            _roleCard(
              'vendor',
              'Restaurant',
              'Manage your food business',
              Icons.restaurant,
            ),
            const SizedBox(height: 16),
            _roleCard(
              'staff',
              'Staff',
              'Lecturer or University Administrator',
              Icons.school,
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Personal details', style: AppTextStyles.subheading),
            const SizedBox(height: 14),
            TextField(
              controller: _fullNameController,
              decoration: const InputDecoration(labelText: 'Full name'),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email address'),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _contactInfoController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Contact info (phone)',
              ),
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<String>(
              initialValue: _selectedGender.isNotEmpty ? _selectedGender : null,
              decoration: const InputDecoration(labelText: 'Gender'),
              items: genders
                  .map(
                    (gender) =>
                        DropdownMenuItem(value: gender, child: Text(gender)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedGender = value);
                }
              },
            ),
            const SizedBox(height: 18),
            InkWell(
              onTap: () async {
                final pickedDate = await showDatePicker(
                  context: context,
                  initialDate: DateTime(2000),
                  firstDate: DateTime(1950),
                  lastDate: DateTime.now(),
                );
                if (pickedDate != null) {
                  setState(() => _selectedDOB = pickedDate);
                }
              },
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Date of birth'),
                child: Text(
                  _selectedDOB != null
                      ? '${_selectedDOB!.day}/${_selectedDOB!.month}/${_selectedDOB!.year}'
                      : 'Select date',
                ),
              ),
            ),
            const SizedBox(height: 18),
            _buildProfilePhotoPicker(),
          ],
        );
      case 2:
        if (_selectedRole == 'student') {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Account details', style: AppTextStyles.subheading),
              const SizedBox(height: 14),
              MatricNumberFields(
                onChanged: (matric, level) {
                  setState(() {
                    _matricNumber = matric;
                    _computedLevel = level;
                  });
                },
              ),
              const SizedBox(height: 18),
              _buildFacultiesErrorBanner(),
              _buildFacultyDropdown(),
              const SizedBox(height: 18),
              _buildStudentDepartmentDropdown(),
            ],
          );
        } else if (_selectedRole == 'vendor') {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Restaurant details', style: AppTextStyles.subheading),
              const SizedBox(height: 14),
              TextField(
                controller: _businessNameController,
                decoration: const InputDecoration(
                  labelText: 'Restaurant name',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Students will see this name when choosing where to eat.',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          );
        } else if (_selectedRole == 'staff') {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Staff details', style: AppTextStyles.subheading),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _selectedStaffRole.isNotEmpty
                    ? _selectedStaffRole
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Select staff role',
                ),
                items: staffSubRoles
                    .map(
                      (role) =>
                          DropdownMenuItem(value: role, child: Text(role)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedStaffRole = value;
                      _selectedFaculty = '';
                      _selectedDepartment = '';
                      _selectedDepartments = [];
                      _departments = [];
                    });
                  }
                },
              ),
              if (_selectedStaffRole == 'Lecturer') ...[
                const SizedBox(height: 18),
                _buildFacultiesErrorBanner(),
                _buildFacultyDropdown(),
                const SizedBox(height: 8),
                if (_selectedDepartments.isNotEmpty)
                  Text(
                    'Selected: ${_selectedDepartments.join(', ')}',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 8),
                _buildDepartmentSelector(),
              ],
            ],
          );
        }
        return const SizedBox();
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Security', style: AppTextStyles.subheading),
            const SizedBox(height: 14),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Login password',
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _confirmPasswordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm password'),
            ),
            if (_selectedRole == 'vendor') ...[
              const SizedBox(height: 18),
              TextField(
                controller: _withdrawalPinController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Withdrawal PIN (4 digits)',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _confirmWithdrawalPinController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Confirm withdrawal PIN',
                  counterText: '',
                ),
              ),
            ],
          ],
        );
      default:
        return const SizedBox();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Create account'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(
                value: (_currentStep + 1) / 4,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
              const SizedBox(height: 20),
              Text(
                'Step ${_currentStep + 1} of 4',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 14),
              _buildStepIndicator(),
              const SizedBox(height: 26),
              _stepContent(),
              const SizedBox(height: 28),
              Row(
                children: [
                  if (_currentStep > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _loading
                            ? null
                            : () => setState(() {
                                _currentStep = (_currentStep - 1).clamp(0, 3);
                              }),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.primary),
                          foregroundColor: AppColors.primary,
                          minimumSize: const Size.fromHeight(54),
                        ),
                        child: Text(
                          'Back',
                          style: AppTextStyles.button.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  if (_currentStep > 0) const SizedBox(width: 16),
                  Expanded(
                    child: SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _nextStep,
                        child: _loading
                            ? const CircularProgressIndicator(
                                color: AppColors.onPrimary,
                              )
                            : Text(
                                _currentStep == 3 ? 'Submit' : 'Next',
                                style: AppTextStyles.button,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
