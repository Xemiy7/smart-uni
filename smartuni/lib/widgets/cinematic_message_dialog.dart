import 'dart:ui';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../utils/image_utils.dart';
import '../utils/sender_display.dart';

Future<void> showCinematicMessageDialog({
  required BuildContext context,
  required String title,
  required String body,
  String? senderName,
  String? senderRole,
  String? senderSubRole,
  String? senderImage,
  String? coverImage,
  String? createdAt,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss message',
    barrierColor: const Color(0xCC0A1628),
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (_, __, ___) => const SizedBox.shrink(),
    transitionBuilder: (ctx, animation, secondaryAnimation, __) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final scale = Tween<double>(begin: 0.94, end: 1).animate(curved);
      final fade = Tween<double>(begin: 0, end: 1).animate(curved);

      return Stack(
        children: [
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: 14 * fade.value,
                sigmaY: 14 * fade.value,
              ),
              child: Container(
                color: const Color(0x660A1628),
              ),
            ),
          ),
          FadeTransition(
            opacity: fade,
            child: ScaleTransition(
              scale: scale,
              child: Center(
                child: _CinematicMessageCard(
                  title: title,
                  body: body,
                  senderName: senderName,
                  senderRole: senderRole,
                  senderSubRole: senderSubRole,
                  senderImage: senderImage,
                  coverImage: coverImage,
                  createdAt: createdAt,
                  onClose: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _CinematicMessageCard extends StatelessWidget {
  final String title;
  final String body;
  final String? senderName;
  final String? senderRole;
  final String? senderSubRole;
  final String? senderImage;
  final String? coverImage;
  final String? createdAt;
  final VoidCallback onClose;

  const _CinematicMessageCard({
    required this.title,
    required this.body,
    this.senderName,
    this.senderRole,
    this.senderSubRole,
    this.senderImage,
    this.coverImage,
    this.createdAt,
    required this.onClose,
  });

  bool get _hasCover =>
      coverImage != null && coverImage!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 560;
    final cardWidth = isWide ? 520.0 : width - 32;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: cardWidth,
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.82),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 40,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: isWide ? _buildHorizontalLayout() : _buildVerticalLayout(),
        ),
      ),
    );
  }

  Widget _buildHorizontalLayout() {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 42,
            child: _buildCoverPanel(height: null),
          ),
          Expanded(
            flex: 58,
            child: _buildContentPanel(),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalLayout() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 200,
            child: _buildCoverPanel(height: 200),
          ),
          _buildContentPanel(),
        ],
      ),
    );
  }

  Widget _buildCoverPanel({double? height}) {
    if (_hasCover) {
      return buildBase64Image(
        coverImage,
        height: height,
        fit: BoxFit.cover,
        placeholder: messageCoverPlaceholder(height: height),
      );
    }
    return messageCoverPlaceholder(height: height);
  }

  Widget _buildContentPanel() {
    final roleLabel = formatSenderRole(
      role: senderRole,
      subRole: senderSubRole,
    );
    final name = senderName?.trim().isNotEmpty == true
        ? senderName!.trim()
        : 'SmartUni';

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SenderAvatar(image: senderImage, name: name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      roleLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 22),
                color: AppColors.textSecondary,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.2,
              color: Color(0xFF0B2D4A),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            body,
            style: const TextStyle(
              fontSize: 15,
              height: 1.55,
              color: AppColors.textSecondary,
            ),
          ),
          if (createdAt != null && createdAt!.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              createdAt!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textCaption,
              ),
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onClose,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Got it'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SenderAvatar extends StatelessWidget {
  final String? image;
  final String name;

  const _SenderAvatar({this.image, required this.name});

  @override
  Widget build(BuildContext context) {
    final bytes = decodeBase64Image(image);
    if (bytes != null) {
      return CircleAvatar(
        radius: 24,
        backgroundColor: const Color(0xFFE8ECF0),
        backgroundImage: MemoryImage(bytes),
      );
    }
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: 24,
      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
      child: Text(
        initial,
        style: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
      ),
    );
  }
}

void showMessageFromAnnouncement(
  BuildContext context,
  Map<String, dynamic> message,
) {
  showCinematicMessageDialog(
    context: context,
    title: message['title']?.toString() ?? 'Message',
    body: message['content']?.toString() ??
        message['message']?.toString() ??
        '',
    senderName: senderDisplayName(message),
    senderRole: message['sender_role']?.toString(),
    senderSubRole: message['sender_sub_role']?.toString(),
    senderImage: message['sender_image']?.toString(),
    coverImage: message['cover_image']?.toString(),
    createdAt: message['created_at']?.toString(),
  );
}
