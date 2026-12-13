import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../theme/app_colors.dart';
import 'widgets/home_header_card.dart';
import 'widgets/main_menu_section.dart';
import 'widgets/recent_diagnosis_section.dart';
import 'widgets/scan_banner_card.dart';
import 'widgets/stats_summary_row.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.homeBackground,
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HomeHeaderCard(
                onSearchChanged: (query) {
                  try {
                    context.read<DashboardProvider>().setSearchQuery(query);
                  } catch (_) {}
                },
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: const [
                    SizedBox(height: 16),

                    ScanBannerCard(),

                    SizedBox(height: 16),

                    StatsSummaryRow(),

                    SizedBox(height: 18),

                    MainMenuSection(),

                    SizedBox(height: 20),

                    RecentDiagnosisSection(),

                    SizedBox(height: 28),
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
