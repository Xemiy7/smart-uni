import 'package:flutter/material.dart';

import '../../services/social_service.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../utils/app_theme_extensions.dart';
import '../../utils/social_rank.dart';

class SocialFriendsScreen extends StatefulWidget {
  const SocialFriendsScreen({super.key});

  @override
  State<SocialFriendsScreen> createState() => _SocialFriendsScreenState();
}

class _SocialFriendsScreenState extends State<SocialFriendsScreen> {
  bool _loading = true;
  String _error = '';
  List<Map<String, dynamic>> _friends = [];
  int _socialCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final card = await SocialService.getSocialCard();
      final friendsData = await SocialService.getFriends();
      final friendsRaw = friendsData['friends'];
      if (!mounted) return;
      setState(() {
        _socialCount = SocialRank.parseCount(card['social_count']);
        _friends = friendsRaw is List
            ? friendsRaw
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : [];
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showFriendDetails(Map<String, dynamic> friend) {
    final name = friend['username']?.toString() ?? 'Student';
    final email = friend['email']?.toString() ?? '—';
    final phone = friend['contact_info']?.toString() ?? '—';
    final department = friend['department']?.toString() ?? '—';
    final matric = friend['matric_no']?.toString() ?? '—';
    final connected = friend['connected_at']?.toString() ?? '';

    showGlassDialog<void>(
      context: context,
      title: Row(
        children: [
          CircleAvatar(
            child: Text(name.substring(0, 1).toUpperCase()),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(name, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _detailTile(Icons.email_outlined, 'Email', email),
          _detailTile(Icons.phone_outlined, 'Phone', phone),
          _detailTile(Icons.apartment_outlined, 'Department', department),
          _detailTile(Icons.badge_outlined, 'Matric', matric),
          if (connected.isNotEmpty)
            _detailTile(Icons.link, 'Connected', connected.split('T').first),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Widget _detailTile(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rank = SocialRank.milestoneFor(_socialCount);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Friends'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: rank.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: rank.color.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(rank.icon, color: rank.color),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$_socialCount friends · ${rank.label}',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_friends.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Center(
                        child: Text(
                          'No friends yet.\nScan a classmate\'s social card to connect.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: context.secondaryText,
                              ),
                        ),
                      ),
                    )
                  else
                    ..._friends.map(
                      (friend) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: rank.color.withValues(alpha: 0.15),
                            child: Text(
                              (friend['username']?.toString() ?? '?')
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: TextStyle(color: rank.color),
                            ),
                          ),
                          title: Text(
                            friend['username']?.toString() ?? 'Student',
                            style: TextStyle(
                              color: context.primaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${friend['department'] ?? ''} • ${friend['matric_no'] ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: context.secondaryText),
                          ),
                          trailing: const Icon(Icons.info_outline),
                          onTap: () => _showFriendDetails(friend),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
