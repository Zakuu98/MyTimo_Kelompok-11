import 'package:flutter/material.dart';
import '../../../widgets/mytimo_bottom_nav.dart';

/// Wrapper Bottom Navigation Bar untuk Modul 4 agar seragam dengan seluruh halaman MyTimo.
class MonitoringBottomNavBar extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int>? onTabSelected;
  final VoidCallback? onScanPressed;

  const MonitoringBottomNavBar({
    super.key,
    this.activeIndex = 4, // Default: Tab 'Monitor' (index 4) aktif
    this.onTabSelected,
    this.onScanPressed,
  });

  @override
  Widget build(BuildContext context) {
    return MyTimoBottomNav(
      activeIndex: activeIndex,
      onTabSelected: onTabSelected,
      onPindaiTap: onScanPressed,
    );
  }
}
