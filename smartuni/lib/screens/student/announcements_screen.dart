import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/app_colors.dart';
import '../../services/announcement_service.dart';
import '../../services/auth_service.dart';
import '../../utils/app_theme_extensions.dart';
import '../../utils/image_utils.dart';
import '../../utils/sender_display.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/cinematic_message_dialog.dart';
import '../../widgets/themed_page_background.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  bool _loading = true;
  List _announcements = [];
  String _error = '';
  bool _isVendor = false;

  @override
  void initState() {
    super.initState();
    _initScreen();
  }

  Future<void> _initScreen() async {
    final role = await AuthService.getUserRole();
    if (!mounted) return;
    setState(() => _isVendor = role.toLowerCase() == 'vendor');
    await _loadAnnouncements();
  }

  Future<void> _loadAnnouncements() async {
    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      final announcements = _isVendor
          ? await AnnouncementService.getGeneralAnnouncements()
          : await AnnouncementService.getAnnouncements();
      setState(() {
        _announcements = announcements;
      });
    } catch (error) {
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _openMessage(Map<String, dynamic> item) {
    showMessageFromAnnouncement(context, item);
  }

  Widget _buildAnnouncementCard(Map<String, dynamic> item) {
    final theme = Theme.of(context);
    final createdAt =
        item['created_at'] ?? item['createdAt'] ?? item['date'] ?? '';
    final sender = senderDisplayName(item);
    final roleLabel = formatSenderRole(
      role: item['sender_role']?.toString(),
      subRole: item['sender_sub_role']?.toString(),
    );
    final hasCover =
        item['cover_image'] != null &&
        item['cover_image'].toString().trim().isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openMessage(item),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: context.cardSurface,
            borderRadius: BorderRadius.circular(20),
            border: context.isDarkMode
                ? Border.all(color: theme.dividerColor)
                : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: context.isDarkMode ? 0.2 : 0.05,
                ),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                ),
                child: SizedBox(
                  width: 88,
                  height: 110,
                  child: hasCover
                      ? buildBase64Image(
                          item['cover_image']?.toString(),
                          fit: BoxFit.cover,
                          placeholder: messageCoverPlaceholder(height: 110),
                        )
                      : messageCoverPlaceholder(height: 110),
                ),
              ),
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['title']?.toString() ?? 'Untitled announcement',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$sender · $roleLabel',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item['content']?.toString() ??
                            item['message']?.toString() ??
                            'No message provided.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: context.secondaryText,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          createdAt.toString(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.secondaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingView() {
    return Column(
      children: List.generate(
        3,
        (index) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Shimmer.fromColors(
            baseColor: context.isDarkMode
                ? const Color(0xFF2A2A2A)
                : AppColors.card,
            highlightColor: context.cardSurface,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: context.cardSurface,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBody: true,
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        title: Text(_isVendor ? 'General announcements' : 'Announcements'),
        backgroundColor: context.isDarkMode
            ? theme.appBarTheme.backgroundColor
            : AppColors.primary,
        foregroundColor: context.isDarkMode
            ? theme.appBarTheme.foregroundColor
            : AppColors.onPrimary,
      ),
      body: SafeArea(
        child: ThemedPageBackground(
          child: RefreshIndicator(
            onRefresh: _loadAnnouncements,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_error.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        _error,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  if (_loading)
                    _buildLoadingView()
                  else if (_announcements.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 32),
                      child: Center(
                        child: Text(
                          'No announcements available yet.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: context.secondaryText,
                          ),
                        ),
                      ),
                    )
                  else
                    Column(
                      children: List.generate(
                        _announcements.length,
                        (index) {
                          final item =
                              _announcements[index] as Map<String, dynamic>;
                          return _buildAnnouncementCard(item);
                        },
                      ),
                    ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 2),
    );
  }
}
