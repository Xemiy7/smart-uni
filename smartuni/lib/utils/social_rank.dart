import 'package:flutter/material.dart';

class SocialMilestone {
  final int minCount;
  final String label;
  final Color color;
  final IconData icon;

  const SocialMilestone({
    required this.minCount,
    required this.label,
    required this.color,
    required this.icon,
  });
}

class SocialRank {
  SocialRank._();

  static const List<SocialMilestone> milestones = [
    SocialMilestone(
      minCount: 0,
      label: 'Newbie',
      color: Color(0xFFB0BEC5),
      icon: Icons.person_outline,
    ),
    SocialMilestone(
      minCount: 1,
      label: 'Explorer',
      color: Color(0xFF607D8B),
      icon: Icons.explore_outlined,
    ),
    SocialMilestone(
      minCount: 5,
      label: 'Connector',
      color: Color(0xFF2196F3),
      icon: Icons.hub_outlined,
    ),
    SocialMilestone(
      minCount: 10,
      label: 'Social Guru',
      color: Color(0xFF4CAF50),
      icon: Icons.psychology_alt_outlined,
    ),
    SocialMilestone(
      minCount: 20,
      label: 'Legend',
      color: Color(0xFF9C27B0),
      icon: Icons.emoji_events_outlined,
    ),
  ];

  static int parseCount(dynamic value) {
    return int.tryParse(value?.toString() ?? '0') ?? 0;
  }

  static SocialMilestone milestoneFor(int count) {
    SocialMilestone current = milestones.first;
    for (final milestone in milestones) {
      if (count >= milestone.minCount) {
        current = milestone;
      }
    }
    return current;
  }

  static String labelFor(int count) => milestoneFor(count).label;

  static Color colorFor(int count) => milestoneFor(count).color;

  static IconData iconFor(int count) => milestoneFor(count).icon;

  static List<SocialMilestone> reachedMilestones(int count) {
    return milestones.where((m) => count >= m.minCount).toList();
  }

  static double progressFor(int count) {
    return (count.clamp(0, 50)) / 50;
  }
}
