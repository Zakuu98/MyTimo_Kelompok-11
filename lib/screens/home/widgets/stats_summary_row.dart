import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/dashboard_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../../providers/plant_provider.dart';
import '../../../theme/app_colors.dart';

/// Baris 3 kartu statistik kebun sesuai Desain Figma Frame: home
/// (Total Tanaman, Perlu Rawat, Daun Sehat)
class StatsSummaryRow extends StatelessWidget {
  const StatsSummaryRow({super.key});

  @override
  Widget build(BuildContext context) {
    PlantProvider? plantProvider;
    try {
      plantProvider = context.watch<PlantProvider>();
    } catch (_) {}

    return Consumer<DashboardProvider>(
      builder: (context, dashboard, _) {
        final plants = plantProvider?.plants;
        final totalCount = plants?.length ?? dashboard.weatherStat.totalDetections;
        final careCount = plants != null
            ? plants
                .where((p) =>
                    p.status.toLowerCase() == 'perlu rawat' ||
                    p.status.toLowerCase() == 'parah')
                .length
            : dashboard.weatherStat.activeThreatCount;
        final healthyCount = plants != null
            ? plants.where((p) => p.status.toLowerCase() == 'sehat').length
            : (totalCount - careCount);

        final totalTanaman = '$totalCount';
        final perluRawat = '$careCount';
        final daunSehat = '$healthyCount';

        return Row(
          children: [
            // Stat 1: Total Tanaman
            Expanded(
              child: GestureDetector(
                onTap: () => _openPlantsWithFilter(context, 'Semua'),
                child: _buildStatCard(
                  value: totalTanaman,
                  label: 'Total Tanaman',
                  valueColor: AppColors.homeStatTotal,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Stat 2: Perlu Rawat
            Expanded(
              child: GestureDetector(
                onTap: () => _openPlantsWithFilter(context, 'Perlu Rawat'),
                child: _buildStatCard(
                  value: perluRawat,
                  label: 'Perlu Rawat',
                  valueColor: AppColors.homeStatCare,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Stat 3: Daun Sehat
            Expanded(
              child: GestureDetector(
                onTap: () => _openPlantsWithFilter(context, 'Sehat'),
                child: _buildStatCard(
                  value: daunSehat,
                  label: 'Daun Sehat',
                  valueColor: AppColors.homeStatHealthy,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _openPlantsWithFilter(BuildContext context, String filter) {
    try {
      context.read<PlantProvider>().setSelectedFilter(filter);
    } catch (_) {}
    try {
      context.read<NavigationProvider>().setIndex(1);
    } catch (_) {}
  }

  Widget _buildStatCard({
    required String value,
    required String label,
    required Color valueColor,
  }) {
    return Container(
      height: 74,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08002600),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 24.0,
                fontWeight: FontWeight.w700,
                color: valueColor,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10.0,
                fontWeight: FontWeight.w400,
                color: AppColors.homeStatLabel,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
