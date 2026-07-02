import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';

class DepartmentSearchScreen extends StatefulWidget {
  const DepartmentSearchScreen({super.key});

  @override
  State<DepartmentSearchScreen> createState() => _DepartmentSearchScreenState();
}

class _DepartmentSearchScreenState extends State<DepartmentSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _departments = [
    'Computer Science',
    'Mechanical Engineering',
    'Electrical Engineering',
    'Civil Engineering',
    'Business Administration',
    'Accounting',
    'Mass Communication',
    'Law',
    'Medicine',
    'Architecture',
  ];
  List<String> _filteredDepartments = [];

  @override
  void initState() {
    super.initState();
    _filteredDepartments = List.from(_departments);
    _searchController.addListener(_filterDepartments);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterDepartments);
    _searchController.dispose();
    super.dispose();
  }

  void _filterDepartments() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      _filteredDepartments = _departments
          .where((department) => department.toLowerCase().contains(query))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Search departments'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Search by department name',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: _filteredDepartments.isEmpty
                    ? Center(
                        child: Text('No departments found.', style: AppTextStyles.body),
                      )
                    : ListView.builder(
                        itemCount: _filteredDepartments.length,
                        itemBuilder: (context, index) {
                          final department = _filteredDepartments[index];
                          return Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                            margin: const EdgeInsets.only(bottom: 14),
                            child: ListTile(
                              title: Text(department, style: AppTextStyles.body),
                              trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Selected $department')),
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
