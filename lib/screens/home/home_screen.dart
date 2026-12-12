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

/// Halaman Dashboard Utama (Home) MyTimo sesuai Desain Figma Frame: home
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
              // Header Gradient Section dengan Floating Search Bar (posisi sama dengan Riwayat)
              HomeHeaderCard(
                onSearchChanged: (query) {
                  try {
                    context.read<DashboardProvider>().setSearchQuery(query);
                  } catch (_) {}
                },
              ),

              // Content Body
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: const [
                    SizedBox(height: 16),

                    // Banner Scan Card
                    ScanBannerCard(),

                    SizedBox(height: 16),

                    // 3 Stats Cards: Total Tanaman, Perlu Rawat, Daun Sehat
                    StatsSummaryRow(),

                    SizedBox(height: 18),

                    // Menu Utama (Data Tanaman, Riwayat Scan, Rencana Rawat, Monitoring)
                    MainMenuSection(),

                    SizedBox(height: 20),

                    // Pemeriksaan Terbaru (Tomat Cherry Blok A & Tomat Servo Bedeng 1)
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
