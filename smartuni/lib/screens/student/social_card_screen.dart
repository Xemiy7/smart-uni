import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_text_styles.dart';
import '../../services/social_service.dart';
import '../../utils/social_rank.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/profile_quote_box.dart';
import '../../widgets/social_count_slider.dart';

class SocialCardScreen extends StatefulWidget {
  const SocialCardScreen({super.key});

  @override
  State<SocialCardScreen> createState() => _SocialCardScreenState();
}

class _SocialCardScreenState extends State<SocialCardScreen> {
  bool _loading = true;
  String _error = '';
  Map<String, dynamic> _card = {};
  List<Map<String, dynamic>> _friends = [];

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
        _card = card;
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

  Future<void> _openScan() async {
    final result = await Navigator.pushNamed(context, AppConstants.socialScan);
    if (result == true) await _load();
  }

  void _showFriendDetails(Map<String, dynamic> friend) {
    final name = friend['username']?.toString() ?? 'Student';
    showGlassDialog<void>(
      context: context,
      title: Text(name),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _detailRow(Icons.email_outlined, friend['email']?.toString() ?? '—'),
          _detailRow(Icons.phone_outlined, friend['contact_info']?.toString() ?? '—'),
          _detailRow(Icons.apartment_outlined, friend['department']?.toString() ?? '—'),
          _detailRow(Icons.badge_outlined, friend['matric_no']?.toString() ?? '—'),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = SocialRank.parseCount(_card['social_count']);
    final rank = SocialRank.milestoneFor(count);
    final qrPayload = _card.isNotEmpty ? SocialService.buildQrPayload(_card) : '';
    final name = _card['username']?.toString() ?? 'Student';
    final matric = _card['matric_no']?.toString() ?? '—';
    final department = _card['department']?.toString() ?? '—';
    final level = _card['level']?.toString() ?? '—';
    final phone = _card['contact_info']?.toString() ?? '—';
    final email = _card['email']?.toString() ?? '—';
    final quote = _card['bio_quote']?.toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Social Card'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit quote',
            onPressed: () async {
              final saved = await editProfileQuote(context, quote: quote);
              if (saved) await _load();
            },
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan friend',
            onPressed: _openScan,
          ),
        ],
      ),
      body: _loading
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
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      SocialCountSlider(count: count),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.primary.withOpacity(0.75),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SmartUni Social Card',
                              style: AppTextStyles.caption.copyWith(
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              name,
                              style: AppTextStyles.heading.copyWith(
                                color: Colors.white,
                                fontSize: 24,
                              ),
                            ),
                            SocialCardQuote(quote: quote),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(rank.icon, color: rank.color, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    '$count friends · ${rank.label}',
                                    style: AppTextStyles.caption.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            _detailRow(Icons.badge_outlined, matric),
                            _detailRow(Icons.apartment_outlined, department),
                            _detailRow(Icons.school_outlined, level),
                            _detailRow(Icons.phone_outlined, phone),
                            _detailRow(Icons.email_outlined, email),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (qrPayload.isNotEmpty)
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: QrImageView(
                              data: qrPayload,
                              version: QrVersions.auto,
                              size: 220,
                              backgroundColor: Colors.white,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Text(
                        'Let friends scan this QR to connect with you on campus.',
                        style: AppTextStyles.caption,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _openScan,
                          icon: const Icon(Icons.qr_code_scanner),
                          label: const Text('Scan a friend\'s card'),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Your friends', style: AppTextStyles.subheading),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              AppConstants.socialFriends,
                            ),
                            child: const Text('View all'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_friends.isEmpty)
                        Text(
                          'No friends yet. Scan a classmate\'s social card to connect.',
                          style: AppTextStyles.body,
                        )
                      else
                        ..._friends.map(
                          (friend) => Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                child: Text(
                                  (friend['username']?.toString() ?? '?')
                                      .substring(0, 1)
                                      .toUpperCase(),
                                ),
                              ),
                              title: Text(
                                friend['username']?.toString() ?? 'Student',
                              ),
                              subtitle: Text(
                                '${friend['department'] ?? ''} • ${friend['matric_no'] ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () => _showFriendDetails(friend),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }

  Widget _detailRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.body.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
