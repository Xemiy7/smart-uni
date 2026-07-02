import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/api_client.dart';
import '../../services/auth_service.dart';
import '../../utils/matric_utils.dart';
import '../../widgets/matric_number_fields.dart';

class CompleteStudentProfileScreen extends StatefulWidget {
  const CompleteStudentProfileScreen({super.key, this.initialProfile = const {}});

  final Map<String, dynamic> initialProfile;

  @override
  State<CompleteStudentProfileScreen> createState() =>
      _CompleteStudentProfileScreenState();
}

class _CompleteStudentProfileScreenState
    extends State<CompleteStudentProfileScreen> {
  List<dynamic> _faculties = [];
  List<dynamic> _departments = [];
  bool _loadingFaculties = true;
  bool _loadingDepartments = false;
  bool _saving = false;
  String _selectedFaculty = '';
  String _selectedDepartment = '';
  String _matricNumber = '';
  String _computedLevel = '100';

  @override
  void initState() {
    super.initState();
    _matricNumber = widget.initialProfile['matric_no']?.toString() ?? '';
    _selectedFaculty = widget.initialProfile['faculty']?.toString() ?? '';
    _selectedDepartment = widget.initialProfile['department']?.toString() ?? '';
    final level = widget.initialProfile['level']?.toString() ?? '';
    if (level.isNotEmpty) _computedLevel = level;
    _fetchFaculties();
  }

  Future<void> _fetchFaculties() async {
    setState(() => _loadingFaculties = true);
    try {
      final response = await ApiClient.get('/auth/faculties');
      if (!mounted) return;
      setState(() {
        _faculties = response is List ? response : [];
        _loadingFaculties = false;
      });
      if (_selectedFaculty.isNotEmpty) {
        final facultyId = _facultyIdFromName(_selectedFaculty);
        if (facultyId > 0) await _fetchDepartments(facultyId);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingFaculties = false);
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
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingDepartments = false);
    }
  }

  void _onFacultySelected(String? value) {
    if (value == null) return;
    setState(() {
      _selectedFaculty = value;
      _selectedDepartment = '';
    });
    _fetchDepartments(_facultyIdFromName(value));
  }

  Future<void> _save() async {
    if (!MatricUtils.isValidMatric(_matricNumber) ||
        _selectedFaculty.isEmpty ||
        _selectedDepartment.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please complete matric (5-digit ID), faculty, and department',
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await AuthService.updateStudentDetails(
        matricNo: _matricNumber,
        faculty: _selectedFaculty,
        department: _selectedDepartment,
        level: _computedLevel,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Complete profile'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Academic details', style: AppTextStyles.heading),
              const SizedBox(height: 8),
              Text(
                'Your level is calculated automatically from your year of entry in the matric number.',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              MatricNumberFields(
                initialMatric:
                    _matricNumber.isEmpty ? null : _matricNumber,
                onChanged: (matric, level) {
                  setState(() {
                    _matricNumber = matric;
                    _computedLevel = level;
                  });
                },
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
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
                hint: const Text('Select your faculty'),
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
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                initialValue:
                    _selectedDepartment.isEmpty ? null : _selectedDepartment,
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
                onChanged: _selectedFaculty.isEmpty ||
                        _loadingDepartments ||
                        _departments.isEmpty
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _selectedDepartment = value);
                        }
                      },
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const CircularProgressIndicator(color: AppColors.onPrimary)
                      : const Text('Save details'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
