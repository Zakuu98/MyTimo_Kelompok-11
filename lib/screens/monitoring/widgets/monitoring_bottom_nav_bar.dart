import 'package:flutter/material.dart';
import '../../../widgets/mytimo_bottom_nav.dart';

class MonitoringBottomNavBar extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int>? onTabSelected;
  final VoidCallback? onScanPressed;

  const MonitoringBottomNavBar({
    super.key,
    this.activeIndex = 4,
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
