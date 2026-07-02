import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/admin_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _users = [];
  String _searchTerm = '';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _loading = true);
    try {
      final users = await AdminService.getAllUsers();
      setState(() => _users = users.cast<Map<String, dynamic>>());
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load users: ${error.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredUsers {
    if (_searchTerm.isEmpty) return _users;
    return _users.where((user) {
      final name = user['name']?.toString().toLowerCase() ?? '';
      final email = user['email']?.toString().toLowerCase() ?? '';
      final search = _searchTerm.toLowerCase();
      return name.contains(search) || email.contains(search);
    }).toList();
  }

  Color _roleColor(String role) {
    switch (role.toLowerCase()) {
      case 'vendor':
        return Colors.green;
      case 'superadmin':
        return Colors.deepPurple;
      case 'lecturer':
        return Colors.orange;
      case 'admin':
        return Colors.red;
      default:
        return AppColors.primary;
    }
  }

  Future<void> _confirmToggleStatus(Map<String, dynamic> user) async {
    final currentStatus = user['status']?.toString().toLowerCase() == 'active' ? 'inactive' : 'active';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Change user status'),
          content: Text('Are you sure you want to mark this user as $currentStatus?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm')),
          ],
        );
      },
    );

    if (confirm == true) {
      _toggleStatus(user, currentStatus);
    }
  }

  Future<void> _toggleStatus(Map<String, dynamic> user, String newStatus) async {
    try {
      await AdminService.updateUserStatus(user['id'].toString(), newStatus);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('User status changed to $newStatus.')),
      );
      _loadUsers();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update status: ${error.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = _filteredUsers;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Manage users'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadUsers,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.surface,
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Search by name or email',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                  ),
                  onChanged: (value) {
                    setState(() => _searchTerm = value);
                  },
                ),
                const SizedBox(height: 24),
                if (_loading)
                  Column(
                    children: List.generate(
                      4,
                      (index) => Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Shimmer.fromColors(
                          baseColor: AppColors.card,
                          highlightColor: AppColors.surface,
                          child: Container(
                            height: 120,
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else if (users.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 60),
                    child: Text('No users match your search.', style: AppTextStyles.body),
                  )
                else
                  Column(
                    children: users.map((user) {
                      final name = user['name']?.toString() ?? 'Unknown';
                      final email = user['email']?.toString() ?? 'No email';
                      final role = user['role']?.toString() ?? 'student';
                      final status = user['status']?.toString() ?? 'inactive';
                      final isActive = status.toLowerCase() == 'active';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.textPrimary.withOpacity(0.04),
                              blurRadius: 14,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(name, style: AppTextStyles.subheading)),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: _roleColor(role).withOpacity(0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(role.toUpperCase(), style: AppTextStyles.caption.copyWith(color: _roleColor(role))),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(email, style: AppTextStyles.body),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isActive ? Colors.green.withOpacity(0.14) : AppColors.textSecondary.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    status.toUpperCase(),
                                    style: AppTextStyles.caption.copyWith(color: isActive ? Colors.green : AppColors.textSecondary),
                                  ),
                                ),
                                const Spacer(),
                                Switch(
                                  activeThumbColor: AppColors.primary,
                                  value: isActive,
                                  onChanged: (_) => _confirmToggleStatus(user),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
