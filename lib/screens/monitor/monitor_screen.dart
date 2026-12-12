import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/plant_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../providers/treatment_provider.dart';
import '../monitoring/monitoring_dashboard_screen.dart';
import '../monitoring/repositories/shared_state_monitoring_repositories.dart';
import '../monitoring/timeline_screen.dart';
import '../plant_list/add_plant_screen.dart';
import '../scan/camera_scan_screen.dart';

/// Halaman Monitoring & Analisis Tanaman sesuai PRD Modul 4 & Tab Bar Desain
class MonitorScreen extends StatelessWidget {
  const MonitorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final plantProvider = context.watch<PlantProvider>();
    ScanHistoryProvider? scanHistoryProvider;
    TreatmentProvider? treatmentProvider;
    try {
      scanHistoryProvider = context.watch<ScanHistoryProvider>();
    } catch (_) {}
    try {
      treatmentProvider = context.watch<TreatmentProvider>();
    } catch (_) {}
    final plants = plantProvider.allPlants;
    final totalPlants = plants.length;
    final healthyCount = plants.where((p) => p.status.toLowerCase() == 'sehat').length;
    final threatCount = totalPlants - healthyCount;
    final healthyRate = totalPlants > 0 ? ((healthyCount / totalPlants) * 100).round() : 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F0),
      body: Column(
        children: [
          // Header Gradient Hijau (compact, sejajar dengan halaman Riwayat & Daftar Tanaman)
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF599151),
                  Color(0xFF2C961B),
                  Color(0xFF6FBD5F),
                ],
                stops: [0.0, 0.55, 1.0],
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(28),
                bottomRight: Radius.circular(28),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x24002600),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          context.read<NavigationProvider>().goBackTab();
                        }
                      },
                      child: Container(
                        width: 36,
                        height: 36,
                        color: Colors.transparent,
                        alignment: Alignment.centerLeft,
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Monitoring & Analisis',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Pantau rekap kesehatan kebun tomat Anda',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              color: Color(0xFFE7FDDD),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Health Summary Cards Row
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Tanaman Sehat',
                          value: '$healthyRate%',
                          subtitle: '$healthyCount dari $totalPlants tanaman',
                          color: const Color(0xFF178401),
                          iconBgColor: const Color(0xFFEAF9E7),
                          icon: Icons.check_circle_outline_rounded,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Perlu Perhatian',
                          value: '$threatCount',
                          subtitle: 'Tanaman bergejala',
                          color: threatCount > 0
                              ? const Color(0xFFD91C1C)
                              : const Color(0xFF178401),
                          iconBgColor: threatCount > 0
                              ? const Color(0xFFFEE2E2)
                              : const Color(0xFFEAF9E7),
                          icon: Icons.warning_amber_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Tombol akses ke Dashboard Monitoring Lengkap (selaras dengan tombol utama lainnya)
                  Container(
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF389D33), Color(0xFF178401)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x38002600),
                          blurRadius: 14,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          if (scanHistoryProvider != null &&
                              treatmentProvider != null) {
                            final sharedPlants = SharedPlantRepository(
                              plantProvider: plantProvider,
                              scanHistoryProvider: scanHistoryProvider,
                            );
                            final sharedScans = SharedScanCountRepository(
                              plantProvider: plantProvider,
                              scanHistoryProvider: scanHistoryProvider,
                            );
                            final sharedDiagnoses = SharedDiagnosisRepository(
                              plantProvider: plantProvider,
                              scanHistoryProvider: scanHistoryProvider,
                            );
                            final sharedTreatments = SharedTreatmentRepository(
                              plantProvider: plantProvider,
                              treatmentProvider: treatmentProvider,
                            );
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MonitoringDashboardScreen(
                                  plantRepository: sharedPlants,
                                  scanCountRepository: sharedScans,
                                  diagnosisRepository: sharedDiagnoses,
                                  treatmentRepository: sharedTreatments,
                                  onNavigateToAddPlant: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const AddPlantScreen(),
                                      ),
                                    );
                                  },
                                  onNavigateToScan: (_) {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const CameraScanScreen(),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          } else {
                            Navigator.pushNamed(context, '/monitoring');
                          }
                        },
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.insights_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Buka Dashboard Monitoring Lengkap',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Section Title: Timeline Kondisi Tanaman
                  const Text(
                    'Timeline Kondisi Tanaman',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF000000),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Rekap pemeriksaan berkala berdasarkan riwayat pemindaian dan identifikasi visual on-device.',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Plant Status Cards
                  ...plants.map((plant) {
                    final scanCount = scanHistoryProvider != null
                        ? scanHistoryProvider.countForPlant(
                            plantId: plant.id,
                            plantName: plant.name,
                          )
                        : plantProvider.getScansForPlant(plant.id).length;
                    final isHealthy = plant.status.toLowerCase() == 'sehat';

                    return GestureDetector(
                      onTap: () {
                        if (scanHistoryProvider != null) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => TimelineScreen(
                                plantId: plant.id,
                                plantRepository: SharedPlantRepository(
                                  plantProvider: plantProvider,
                                  scanHistoryProvider: scanHistoryProvider!,
                                ),
                                diagnosisRepository: SharedDiagnosisRepository(
                                  plantProvider: plantProvider,
                                  scanHistoryProvider: scanHistoryProvider,
                                ),
                              ),
                            ),
                          );
                        } else {
                          Navigator.pushNamed(context, '/monitoring');
                        }
                      },
                      child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x08002600),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  plant.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: plant.badgeBgColor,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  plant.status,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: plant.badgeTextColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                size: 13,
                                color: Color(0xFF389D33),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${plant.location} • ${plant.variety.isNotEmpty ? plant.variety : "Umum"}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: isHealthy ? 1.0 : 0.6,
                              minHeight: 6,
                              backgroundColor: const Color(0xFFF1F5F9),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isHealthy
                                    ? const Color(0xFF389D33)
                                    : const Color(0xFFFFA000),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                size: 12,
                                color: Color(0xFF8E8E8E),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  plant.plantingDate != null &&
                                          plant.plantingDate!.isNotEmpty
                                      ? '$scanCount kali pemindaian • Tanam ${plant.plantingDate}'
                                      : '$scanCount kali pemindaian • Usia ${plant.hst} HST',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 11,
                                    color: Color(0xFF8E8E8E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required Color iconBgColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08002600),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: Color(0xFF8E8E8E),
            ),
          ),
        ],
      ),
    );
  }
}
