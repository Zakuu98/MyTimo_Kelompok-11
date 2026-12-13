import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/navigation_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/mytimo_bottom_nav.dart';
import 'home/home_screen.dart';
import 'monitor/monitor_screen.dart';
import 'plant_list/plant_list_screen.dart';
import 'scan/scan_history_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  static bool isMounted = false;

  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  @override
  void initState() {
    super.initState();
    MainNavigationScreen.isMounted = true;
  }

  @override
  void dispose() {
    MainNavigationScreen.isMounted = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NavigationProvider>(
      builder: (context, nav, _) {
        final canPopRoot = nav.currentIndex == 0 && !nav.canGoBackTab;
        return PopScope(
          canPop: canPopRoot,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              nav.goBackTab();
            }
          },
          child: Scaffold(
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
          ),
        );
      },
    );
  }
}
