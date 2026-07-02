import 'dart:ui';

import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../constants/glass_theme.dart';

class BottomNavBar extends StatefulWidget {
  final int currentIndex;
  final Function(int)? onTap;

  const BottomNavBar({super.key, required this.currentIndex, this.onTap});

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  String _role = '';
  bool _isStaff = false;
  bool _isVendor = false;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('user_role') ?? '';
    if (!mounted) return;
    setState(() {
      _role = role.toLowerCase();
      _isStaff = _role == 'staff' || _role == 'admin';
      _isVendor = _role == 'vendor';
    });
  }

  List<Widget> _icons() {
    if (_isStaff) {
      return const [
        Icon(Icons.home_outlined, size: 26, color: Colors.white),
        Icon(Icons.chat_bubble_outline, size: 26, color: Colors.white),
        Icon(Icons.notifications_none, size: 26, color: Colors.white),
        Icon(Icons.person_outline, size: 26, color: Colors.white),
      ];
    }
    if (_isVendor) {
      return const [
        Icon(Icons.home_outlined, size: 26, color: Colors.white),
        Icon(Icons.qr_code_scanner, size: 26, color: Colors.white),
        Icon(Icons.notifications_none, size: 26, color: Colors.white),
        Icon(Icons.person_outline, size: 26, color: Colors.white),
      ];
    }
    return const [
      Icon(Icons.home_outlined, size: 26, color: Colors.white),
      Icon(Icons.restaurant_outlined, size: 26, color: Colors.white),
      Icon(Icons.notifications_none, size: 26, color: Colors.white),
      Icon(Icons.person_outline, size: 26, color: Colors.white),
    ];
  }

  void _navigateTo(BuildContext context, int index) {
    if (_isStaff) {
      switch (index) {
        case 0:
          Navigator.pushReplacementNamed(context, AppConstants.staffDashboard);
        case 1:
          Navigator.pushReplacementNamed(context, AppConstants.chooseRecipient);
        case 2:
          Navigator.pushReplacementNamed(
            context,
            AppConstants.studentAnnouncements,
          );
        case 3:
          Navigator.pushReplacementNamed(context, AppConstants.studentProfile);
      }
      return;
    }
    if (_isVendor) {
      switch (index) {
        case 0:
          Navigator.pushReplacementNamed(context, AppConstants.vendorDashboard);
        case 1:
          Navigator.pushReplacementNamed(
            context,
            AppConstants.vendorScanBalance,
          );
        case 2:
          Navigator.pushReplacementNamed(
            context,
            AppConstants.studentAnnouncements,
          );
        case 3:
          Navigator.pushReplacementNamed(context, AppConstants.studentProfile);
      }
      return;
    }
    switch (index) {
      case 0:
        Navigator.pushReplacementNamed(context, AppConstants.studentDashboard);
      case 1:
        Navigator.pushReplacementNamed(context, AppConstants.studentFeeding);
      case 2:
        Navigator.pushReplacementNamed(
          context,
          AppConstants.studentAnnouncements,
        );
      case 3:
        Navigator.pushReplacementNamed(context, AppConstants.studentProfile);
    }
  }

  void _handleTap(int index) {
    if (index == widget.currentIndex) return;
    if (widget.onTap != null) {
      widget.onTap!(index);
    } else {
      _navigateTo(context, index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final icons = _icons();
    if (icons.isEmpty) return const SizedBox.shrink();

    const barHeight = 62.0;

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: barHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.32),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: Container(
                      height: barHeight,
                      color: const Color(0xFF141820).withValues(alpha: 0.92),
                    ),
                  ),
                ),
              ),
            ),
            CurvedNavigationBar(
              index: widget.currentIndex.clamp(0, icons.length - 1),
              height: barHeight,
              backgroundColor: Colors.transparent,
              color: Colors.transparent,
              buttonBackgroundColor: GlassTheme.accentLime,
              animationDuration: const Duration(milliseconds: 420),
              animationCurve: Curves.easeOutCubic,
              items: icons,
              onTap: _handleTap,
            ),
          ],
        ),
      ),
    );
  }
}
