import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/plant_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../providers/treatment_provider.dart';
import '../../services/scan_access_helper.dart';
import '../monitoring/monitoring_dashboard_screen.dart';
import '../monitoring/repositories/monitoring_record_repository_interface.dart';
import '../monitoring/repositories/shared_state_monitoring_repositories.dart';
import '../plant_list/add_plant_screen.dart';

/// Halaman Monitor Tab Utama — langsung menampilkan halaman utama Monitoring Tanaman
/// sesuai Requirement 2 tanpa layar ringkasan terpisah.
class MonitorScreen extends StatelessWidget {
  const MonitorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final plantProvider = context.watch<PlantProvider>();

    AuthProvider? authProvider;
    try {
      authProvider = context.watch<AuthProvider>();
    } catch (_) {}

    ScanHistoryProvider? scanHistoryProvider;
    try {
      scanHistoryProvider = context.watch<ScanHistoryProvider>();
    } catch (_) {}

    TreatmentProvider? treatmentProvider;
    try {
      treatmentProvider = context.watch<TreatmentProvider>();
    } catch (_) {}

    final effectiveScanProvider = scanHistoryProvider ?? ScanHistoryProvider();
    final effectiveTreatmentProvider = treatmentProvider ?? TreatmentProvider();

    final sharedPlants = SharedPlantRepository(
      plantProvider: plantProvider,
      scanHistoryProvider: effectiveScanProvider,
    );
    final sharedScans = SharedScanCountRepository(
      plantProvider: plantProvider,
      scanHistoryProvider: effectiveScanProvider,
    );
    final sharedDiagnoses = SharedDiagnosisRepository(
      plantProvider: plantProvider,
      scanHistoryProvider: effectiveScanProvider,
    );
    final sharedTreatments = SharedTreatmentRepository(
      plantProvider: plantProvider,
      treatmentProvider: effectiveTreatmentProvider,
    );

    final activeUserId = authProvider?.activeStorageUserId ?? plantProvider.userId;
    final plantSig =
        plantProvider.plants.map((p) => '${p.id}:${p.name}:${p.status}').join(',');
    final scanSig =
        effectiveScanProvider.items.map((s) => '${s.id}:${s.diseaseName}').join(',');
    final treatSig = effectiveTreatmentProvider.plans.length.toString();
    final refreshSignal = '$activeUserId|$plantSig|$scanSig|$treatSig';

    return MonitoringDashboardScreen(
      showBottomNav: false,
      refreshSignal: refreshSignal,
      plantRepository: sharedPlants,
      scanCountRepository: sharedScans,
      diagnosisRepository: sharedDiagnoses,
      treatmentRepository: sharedTreatments,
      recordRepository: InMemoryMonitoringRecordRepository.shared,
      onNavigateToAddPlant: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const AddPlantScreen(),
          ),
        );
      },
      onNavigateToScan: (plantId) {
        String? pName;
        try {
          pName = plantProvider.plants.firstWhere((p) => p.id == plantId).name;
        } catch (_) {}
        ScanAccessHelper.launchCameraScan(context, plantName: pName);
      },
    );
  }
}
