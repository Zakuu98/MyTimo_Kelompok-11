import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/navigation_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/mytimo_bottom_nav.dart';
import 'home/home_screen.dart';
import 'monitor/monitor_screen.dart';
import 'plant_list/plant_list_screen.dart';
import 'scan/scan_history_screen.dart';

class MainNavigationScreen extends StatelessWidget {
  const MainNavigationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<NavigationProvider>(
      builder: (context, nav, _) {
        return Scaffold(
          backgroundColor: AppColors.homeBackground,
          body: IndexedStack(
            index: nav.currentIndex,
            children: const [
              HomeScreen(),
              PlantListScreen(),
              HomeScreen(),
              ScanHistoryScreen(isEmbeddedInNav: true),
              MonitorScreen(),
            ],
          ),
          bottomNavigationBar: MyTimoBottomNav(
            activeIndex: nav.currentIndex,
            onTabSelected: nav.setIndex,
          ),
        );
      },
    );
  }
}
