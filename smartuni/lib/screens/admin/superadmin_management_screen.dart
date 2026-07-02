import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';
import '../../services/superadmin_service.dart';
import '../../utils/app_theme_extensions.dart';
import '../../widgets/themed_page_background.dart';

class SuperadminManagementScreen extends StatefulWidget {
  const SuperadminManagementScreen({super.key});

  @override
  State<SuperadminManagementScreen> createState() =>
      _SuperadminManagementScreenState();
}

class _SuperadminManagementScreenState extends State<SuperadminManagementScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  bool _loading = true;
  String _error = '';
  List<Map<String, dynamic>> _pending = [];
  List<Map<String, dynamic>> _users = [];
  String _search = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final pending = await SuperadminService.getPendingRegistrations();
      final users = await SuperadminService.getAllUsers();
      if (!mounted) return;
      setState(() {
        _pending = pending;
        _users = users;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredUsers {
    if (_search.trim().isEmpty) return _users;
    final q = _search.toLowerCase().trim();
    return _users.where((u) => _matchesSearch(u, q)).toList();
  }

  List<Map<String, dynamic>> get _sortedFilteredUsers {
    final list = List<Map<String, dynamic>>.from(_filteredUsers);
    list.sort((a, b) {
      final roleCmp = _roleOrder(a).compareTo(_roleOrder(b));
      if (roleCmp != 0) return roleCmp;
      return (a['username']?.toString() ?? '')
          .toLowerCase()
          .compareTo((b['username']?.toString() ?? '').toLowerCase());
    });
    return list;
  }

  List<MapEntry<String, List<Map<String, dynamic>>>> get _userGroups {
    final groups = <String, List<Map<String, dynamic>>>{};
    final order = <String>[];
    for (final user in _sortedFilteredUsers) {
      final label = _groupLabel(user);
      if (!groups.containsKey(label)) {
        groups[label] = [];
        order.add(label);
      }
      groups[label]!.add(user);
    }
    return order.map((label) => MapEntry(label, groups[label]!)).toList();
  }

  bool _matchesSearch(Map<String, dynamic> user, String query) {
    final haystack = [
      user['username'],
      user['email'],
      user['role'],
      user['sub_role'],
      user['business_name'],
      user['matric_no'],
      user['staff_department'],
      user['student_department'],
      user['contact_info'],
      user['status'],
      _typeLabel(user),
      _displayRole(user),
      _groupLabel(user),
    ];
    return haystack.any(
      (value) => value?.toString().toLowerCase().contains(query) ?? false,
    );
  }

  int _roleOrder(Map<String, dynamic> user) {
    final role = user['role']?.toString() ?? '';
    final sub = user['sub_role']?.toString() ?? '';
    if (sub == 'superadmin') return 0;
    if (sub == 'university_admin') return 1;
    if (sub == 'lecturer') return 2;
    if (role == 'staff') return 3;
    if (role == 'admin') return 4;
    if (role == 'vendor') return 5;
    if (role == 'student') return 6;
    return 7;
  }

  String _groupLabel(Map<String, dynamic> user) {
    final label = _typeLabel(user);
    if (label == 'student') return 'Students';
    return label;
  }

  String _displayRole(Map<String, dynamic> user) {
    final sub = user['sub_role']?.toString();
    if (sub != null && sub.isNotEmpty) {
      return sub.replaceAll('_', ' ');
    }
    return user['role']?.toString() ?? '—';
  }

  String _typeLabel(Map<String, dynamic> user) {
    final role = user['role']?.toString() ?? '';
    if (role == 'vendor') return 'Restaurant';
    if (role == 'staff') {
      switch (user['sub_role']?.toString()) {
        case 'superadmin':
          return 'Super Admin';
        case 'lecturer':
          return 'Lecturer';
        case 'university_admin':
          return 'University Admin';
        default:
          return 'Staff';
      }
    }
    return role;
  }

  Future<void> _approve(Map<String, dynamic> user) async {
    final id = user['id']?.toString() ?? '';
    if (id.isEmpty) return;
    try {
      await SuperadminService.approveRegistration(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${user['username']} approved')),
      );
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _reject(Map<String, dynamic> user) async {
    final id = user['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject registration?'),
        content: Text(
          'Reject ${user['username']}? They will not be able to log in.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await SuperadminService.rejectRegistration(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registration rejected')),
      );
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final id = user['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete user?'),
        content: Text(
          'Permanently delete ${user['username']}? This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await SuperadminService.deleteUser(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User deleted')),
      );
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  void _showUserDetails(Map<String, dynamic> user) {
    final hash = user['password_hash']?.toString() ?? '—';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          decoration: BoxDecoration(
            color: Theme.of(ctx).scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(user['username']?.toString() ?? 'User',
                    style: AppTextStyles.heading.copyWith(fontSize: 22)),
                const SizedBox(height: 4),
                Text(user['email']?.toString() ?? '',
                    style: AppTextStyles.body),
                const SizedBox(height: 16),
                _detailTile('Role', _displayRole(user)),
                _detailTile('Type', _typeLabel(user)),
                _detailTile('Status', user['status']?.toString() ?? 'active'),
                _detailTile('Contact', user['contact_info']?.toString() ?? '—'),
                if (user['business_name'] != null)
                  _detailTile('Restaurant', user['business_name'].toString()),
                if (user['staff_department'] != null)
                  _detailTile('Department', user['staff_department'].toString()),
                if (user['matric_no'] != null)
                  _detailTile('Matric', user['matric_no'].toString()),
                _detailTile('Created', user['created_at']?.toString() ?? '—'),
                const SizedBox(height: 12),
                Text('Password hash',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w700,
                    )),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.cardSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(ctx).dividerColor),
                  ),
                  child: SelectableText(
                    hash,
                    style: AppTextStyles.caption.copyWith(
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: hash));
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('Hash copied')),
                        );
                      },
                      icon: const Icon(Icons.copy_outlined),
                      tooltip: 'Copy hash',
                    ),
                    const Spacer(),
                    if (user['status']?.toString() == 'pending') ...[
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _reject(user);
                        },
                        child: const Text('Reject'),
                      ),
                      FilledButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _approve(user);
                        },
                        child: const Text('Approve'),
                      ),
                    ] else
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _deleteUser(user);
                        },
                        child: Text(
                          'Delete',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(child: Text(value, style: AppTextStyles.body)),
        ],
      ),
    );
  }

  Widget _pendingCard(Map<String, dynamic> user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: Icon(
                  user['role'] == 'vendor'
                      ? Icons.restaurant_outlined
                      : Icons.badge_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user['username']?.toString() ?? 'User',
                      style: AppTextStyles.subheading.copyWith(fontSize: 16),
                    ),
                    Text(
                      _typeLabel(user),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Pending',
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.orange.shade800,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(user['email']?.toString() ?? '', style: AppTextStyles.body),
          if (user['business_name'] != null) ...[
            const SizedBox(height: 4),
            Text(
              'Restaurant: ${user['business_name']}',
              style: AppTextStyles.caption,
            ),
          ],
          if (user['staff_department'] != null ||
              (user['departments'] is List &&
                  (user['departments'] as List).isNotEmpty)) ...[
            const SizedBox(height: 4),
            Text(
              'Department: ${user['staff_department'] ?? (user['departments'] as List).join(', ')}',
              style: AppTextStyles.caption,
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              TextButton(
                onPressed: () => _showUserDetails(user),
                child: const Text('Details'),
              ),
              const Spacer(),
              OutlinedButton(
                onPressed: () => _reject(user),
                child: const Text('Reject'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => _approve(user),
                child: const Text('Accept'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String label, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 6),
      child: Row(
        children: [
          Text(
            label,
            style: AppTextStyles.subheading.copyWith(
              fontSize: 15,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _userTile(Map<String, dynamic> user) {
    final status = user['status']?.toString() ?? 'active';
    Color statusColor;
    switch (status) {
      case 'active':
        statusColor = Colors.green;
      case 'pending':
        statusColor = Colors.orange;
      case 'rejected':
        statusColor = AppColors.error;
      default:
        statusColor = AppColors.textSecondary;
    }

    return ListTile(
      onTap: () => _showUserDetails(user),
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
        child: Text(
          (user['username']?.toString().isNotEmpty == true
                  ? user['username'].toString()[0]
                  : '?')
              .toUpperCase(),
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      title: Text(user['username']?.toString() ?? 'User'),
      subtitle: Text(
        '${_typeLabel(user)} · ${user['email']}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          status,
          style: AppTextStyles.caption.copyWith(
            color: statusColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        title: const Text('Permissions & Users'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.primary,
          tabs: [
            Tab(text: 'Requests (${_pending.length})'),
            const Tab(text: 'All users'),
          ],
        ),
      ),
      body: ThemedPageBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error.isNotEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error, style: AppTextStyles.body),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadAll,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : TabBarView(
                    controller: _tabs,
                    children: [
                      RefreshIndicator(
                        onRefresh: _loadAll,
                        child: _pending.isEmpty
                            ? ListView(
                                children: const [
                                  SizedBox(height: 80),
                                  Center(
                                    child: Text('No pending registration requests'),
                                  ),
                                ],
                              )
                            : ListView(
                                padding: const EdgeInsets.all(20),
                                children: _pending.map(_pendingCard).toList(),
                              ),
                      ),
                      RefreshIndicator(
                        onRefresh: _loadAll,
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                              child: TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: 'Search by name, email, role, matric...',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: _search.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _search = '');
                                          },
                                        )
                                      : null,
                                  filled: true,
                                  fillColor: context.cardSurface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                onChanged: (v) => setState(() => _search = v),
                              ),
                            ),
                            if (_search.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${_sortedFilteredUsers.length} result(s)',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            Expanded(
                              child: _sortedFilteredUsers.isEmpty
                                  ? ListView(
                                      children: [
                                        const SizedBox(height: 48),
                                        Center(
                                          child: Text(
                                            _search.isEmpty
                                                ? 'No users found'
                                                : 'No users match "$_search"',
                                            style: AppTextStyles.body,
                                          ),
                                        ),
                                      ],
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 8,
                                      ),
                                      itemCount: _userGroups.fold<int>(
                                        0,
                                        (sum, g) => sum + 1 + g.value.length,
                                      ),
                                      itemBuilder: (context, index) {
                                        var cursor = 0;
                                        for (final group in _userGroups) {
                                          if (cursor == index) {
                                            return _sectionHeader(
                                              group.key,
                                              group.value.length,
                                            );
                                          }
                                          cursor++;
                                          for (final user in group.value) {
                                            if (cursor == index) {
                                              return Column(
                                                children: [
                                                  _userTile(user),
                                                  const Divider(height: 1),
                                                ],
                                              );
                                            }
                                            cursor++;
                                          }
                                        }
                                        return const SizedBox.shrink();
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
