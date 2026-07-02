import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../utils/social_rank.dart';
import 'glass/glass_container.dart';

class SocialCountSlider extends StatelessWidget {
  final int count;
  final VoidCallback? onTap;

  const SocialCountSlider({
    super.key,
    required this.count,
    this.onTap,
  });

  void _handleTap(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }
    Navigator.pushNamed(context, AppConstants.socialFriends);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = SocialRank.milestoneFor(count);
    final reached = SocialRank.reachedMilestones(count);
    final progress = SocialRank.progressFor(count);
    final trackColor = theme.brightness == Brightness.dark
        ? const Color(0xFF2A2A2A)
        : const Color(0xFFE8EDF2);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _handleTap(context),
        borderRadius: BorderRadius.circular(12),
        child: GlassContainer(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          borderRadius: 12,
          blurSigma: 10,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(current.icon, color: current.color, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Social: $count',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: current.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      current.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: current.color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              if (reached.length > 1) ...[
                const SizedBox(height: 8),
                Row(
                  children: reached.map((milestone) {
                    final isCurrent = milestone.minCount == current.minCount;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(
                        milestone.icon,
                        size: isCurrent ? 18 : 15,
                        color: milestone.color.withValues(
                          alpha: isCurrent ? 1 : 0.85,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Stack(
                  children: [
                    Container(height: 6, color: trackColor),
                    FractionallySizedBox(
                      widthFactor: progress.clamp(0.02, 1.0),
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          gradient: reached.length <= 1
                              ? null
                              : LinearGradient(
                                  colors: reached.map((m) => m.color).toList(),
                                ),
                          color: reached.length <= 1 ? current.color : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
