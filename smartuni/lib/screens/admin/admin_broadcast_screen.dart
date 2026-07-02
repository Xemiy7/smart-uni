import 'package:flutter/material.dart';

import '../../utils/app_theme_extensions.dart';
import '../../widgets/themed_page_background.dart';
import '../../constants/app_colors.dart';
import '../../services/admin_service.dart';
import '../../services/auth_service.dart';

class AdminBroadcastScreen extends StatefulWidget {
  const AdminBroadcastScreen({super.key});

  @override
  State<AdminBroadcastScreen> createState() => _AdminBroadcastScreenState();
}

class _AdminBroadcastScreenState extends State<AdminBroadcastScreen> {
  final TextEditingController _messageController = TextEditingController();
  String _target = 'all';
  bool _sending = false;
  final List<Map<String, String>> _history = [];
  String _senderId = 'admin';

  @override
  void initState() {
    super.initState();
    _loadSender();
  }

  Future<void> _loadSender() async {
    try {
      final userId = await AuthService.getUserId();
      if (mounted && userId.isNotEmpty) {
        setState(() => _senderId = userId);
      }
    } catch (_) {
      // ignore and keep default
    }
  }

  Future<void> _sendBroadcast() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a message before sending.')),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      await AdminService.sendBroadcastMessage(_senderId, message);
      setState(() {
        _history.insert(0, {
          'message': message,
          'target': _target,
          'date': DateTime.now().toString().split(' ').first,
        });
        _messageController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Broadcast sent successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Broadcast failed: ${error.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _buildHistoryItem(Map<String, String> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.cardSurface,
        borderRadius: BorderRadius.circular(22),
        border: context.isDarkMode
            ? Border.all(color: Theme.of(context).dividerColor)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item['target']?.toUpperCase() ?? 'ALL',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Text(
                item['date'] ?? '',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item['message'] ?? '',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.secondaryText,
                ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        elevation: 0,
        title: const Text('Broadcast message'),
      ),
      body: SafeArea(
        child: ThemedPageBackground(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Send a message to your users',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _messageController,
                  minLines: 4,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText: 'Type your broadcast message here...',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _target,
                  decoration: const InputDecoration(
                    labelText: 'Target audience',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All Users')),
                    DropdownMenuItem(value: 'student', child: Text('Students Only')),
                    DropdownMenuItem(value: 'vendor', child: Text('Vendors Only')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _target = value);
                    }
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _sending ? null : _sendBroadcast,
                    child: _sending
                        ? const CircularProgressIndicator(color: AppColors.onPrimary)
                        : const Text('Send broadcast'),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Message history',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                if (_history.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      'No broadcasts sent yet.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: context.secondaryText,
                      ),
                    ),
                  )
                else
                  Column(children: _history.map(_buildHistoryItem).toList()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
