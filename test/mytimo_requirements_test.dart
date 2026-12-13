import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:mytimo/models/plant_model.dart';
import 'package:mytimo/providers/auth_provider.dart';
import 'package:mytimo/providers/dashboard_provider.dart';
import 'package:mytimo/providers/navigation_provider.dart';
import 'package:mytimo/providers/plant_provider.dart';
import 'package:mytimo/providers/scan_history_provider.dart';
import 'package:mytimo/providers/treatment_provider.dart';
import 'package:mytimo/screens/home/widgets/stats_summary_row.dart';
import 'package:mytimo/screens/monitor/monitor_screen.dart';
import 'package:mytimo/screens/monitoring/models/diagnosis_summary.dart';
import 'package:mytimo/screens/monitoring/models/plant_summary.dart';
import 'package:mytimo/screens/monitoring/models/statistics_models.dart';
import 'package:mytimo/screens/monitoring/monitoring_dashboard_screen.dart';
import 'package:mytimo/screens/monitoring/repositories/diagnosis_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/plant_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/scan_count_repository_interface.dart';
import 'package:mytimo/screens/plant_list/plant_detail_screen.dart';
import 'package:mytimo/screens/scan/scan_history_detail_screen.dart';
import 'package:mytimo/screens/treatment/add_treatment_screen.dart';
import 'package:mytimo/services/scan_access_helper.dart';

void main() {
  testWidgets('1. Home StatsSummaryRow syncs dynamically with PlantProvider',
      (tester) async {
    final plantProvider = PlantProvider();
    plantProvider.clearAllPlants();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => DashboardProvider()),
          ChangeNotifierProvider(create: (_) => NavigationProvider()),
          ChangeNotifierProvider.value(value: plantProvider),
        ],
        child: const MaterialApp(
          home: Scaffold(body: StatsSummaryRow()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('0'), findsNWidgets(3));

    plantProvider.addPlant(const PlantModel(
      id: 'p_new_1',
      name: 'Tomat Tes',
      variety: 'Cherry',
      hst: 10,
      location: 'Blok A',
      status: 'Sehat',
      badgeText: 'Sehat',
      imagePath: '',
    ));
    await tester.pump();

    expect(find.text('1'), findsNWidgets(2)); // Total=1, Sehat=1
    expect(find.text('0'), findsOneWidget); // Perlu Rawat=0
  });

  testWidgets('2. Scan validation blocks scan when no plants are registered',
      (tester) async {
    final plantProvider = PlantProvider();
    plantProvider.clearAllPlants();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: plantProvider),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => ScanAccessHelper.ensurePlantRegistered(ctx),
                child: const Text('Pindai'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Pindai'));
    await tester.pumpAndSettle();

    expect(find.text('Belum Ada Tanaman Terdaftar'), findsOneWidget);
    expect(find.text('Daftar Tanaman'), findsOneWidget);
  });

  testWidgets('4. PlantDetailScreen tabs Riwayat, Rencana, Monitor show plant data',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final plantProvider = PlantProvider();
    final targetPlant = plantProvider.plants.first; // Tomat Cherry Blok A

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => DashboardProvider()),
          ChangeNotifierProvider(create: (_) => NavigationProvider()),
          ChangeNotifierProvider.value(value: plantProvider),
          ChangeNotifierProvider(create: (_) => ScanHistoryProvider()),
          ChangeNotifierProvider(create: (_) => TreatmentProvider()),
        ],
        child: MaterialApp(
          home: PlantDetailScreen(plant: targetPlant),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Riwayat').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Early Blight'), findsWidgets);

    await tester.tap(find.text('Rencana'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Rencana Perawatan'), findsOneWidget);

    await tester.tap(find.text('Monitor').first);
    await tester.pumpAndSettle();
    expect(find.text('Detail Monitoring Tanaman'), findsOneWidget);
  });

  testWidgets(
      '5. AddTreatmentScreen auto-fills Dasar Diagnosis from latest scan as read-only',
      (tester) async {
    final plantProvider = PlantProvider();
    final scanProvider = ScanHistoryProvider();
    final treatmentProvider = TreatmentProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: plantProvider),
          ChangeNotifierProvider.value(value: scanProvider),
          ChangeNotifierProvider.value(value: treatmentProvider),
          ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ],
        child: const MaterialApp(
          home: AddTreatmentScreen(
            initialPlantId: 'plt_03',
            initialPlantName: 'Tomat Mawar Bedeng 4',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Late Blight (89.5%)'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);

    // Pastikan TextFormField dasar diagnosis tidak dapat diedit (enabled: false)
    final lockedField = tester.widget<TextFormField>(
      find.byKey(const ValueKey('Late Blight (89.5%) • 01 Okt 2026, 16:30')),
    );
    expect(lockedField.enabled, isFalse);
  });

  testWidgets(
      'MonitorScreen langsung membuka halaman Monitoring Tanaman tanpa layar ringkasan',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => NavigationProvider()),
          ChangeNotifierProvider(create: (_) => PlantProvider()),
          ChangeNotifierProvider(create: (_) => ScanHistoryProvider()),
          ChangeNotifierProvider(create: (_) => TreatmentProvider()),
        ],
        child: const MaterialApp(home: MonitorScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MonitoringDashboardScreen), findsOneWidget);
    expect(find.text('Monitoring Tanaman'), findsOneWidget);
    expect(find.text('Timeline'), findsOneWidget);
    expect(find.text('Perbandingan'), findsOneWidget);
    expect(find.text('Statistik'), findsOneWidget);
    expect(find.text('Rekap Laporan'), findsOneWidget);
    expect(find.text('Scan Terakhir'), findsOneWidget);
  });

  testWidgets(
      '8 & 9. MonitoringDashboardScreen shows Scan Terakhir and navigates to ScanHistoryDetailScreen',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final scanProvider = ScanHistoryProvider();
    final firstScan = scanProvider.items.first;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => NavigationProvider()),
          ChangeNotifierProvider(create: (_) => PlantProvider()),
          ChangeNotifierProvider.value(value: scanProvider),
          ChangeNotifierProvider(create: (_) => TreatmentProvider()),
        ],
        child: MaterialApp(
          home: MonitoringDashboardScreen(
            initialPlantId: 'plt_01',
            plantRepository: const _SinglePlantRepo(),
            scanCountRepository: const MockScanCountRepository(
              defaultScanCount: 1,
              delay: Duration.zero,
            ),
            diagnosisRepository: _SingleDiagnosisRepo(firstScan.id),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Scan Terakhir'), findsOneWidget);
    expect(find.text('Pemeriksaan Terbaru Tanaman Ini'), findsNothing);

    await tester.tap(find.textContaining('Early Blight').last);
    await tester.pumpAndSettle();

    expect(find.byType(ScanHistoryDetailScreen), findsOneWidget);
  });
}

class _SinglePlantRepo implements PlantRepositoryInterface {
  const _SinglePlantRepo();

  @override
  Future<int> getPlantCount() async => 1;

  @override
  Future<List<PlantSummary>> getPlantSummaries() async => [
        const PlantSummary(
          id: 'plt_01',
          name: 'Tomat Cherry Blok A',
          imagePath: 'assets/custom_assets/images/jamur_septoria.png',
          isActive: true,
          scanCount: 1,
        ),
      ];
}

class _SingleDiagnosisRepo implements DiagnosisRepositoryInterface {
  final String scanId;
  _SingleDiagnosisRepo(this.scanId);

  @override
  Future<DiagnosisSummary?> getLatestDiagnosis(String plantId) async =>
      DiagnosisSummary(
        scanId: scanId,
        diseaseName: 'Early Blight',
        confidence: 0.942,
        date: DateTime(2026, 10, 6, 14, 20),
        photoPath: 'assets/custom_assets/images/jamur_septoria.png',
      );

  @override
  Future<List<DiagnosisSummary>> getRecentDiagnoses(String plantId,
      {int limit = 2}) async {
    final latest = await getLatestDiagnosis(plantId);
    return latest != null ? [latest] : const [];
  }

  @override
  Future<List<DiagnosisSummary>> getDiagnosisHistory(String plantId) =>
      getRecentDiagnoses(plantId);

  @override
  Future<List<PlantDiagnosisEntry>> getAllDiagnoses() async => const [];

  @override
  Future<DiagnosisSummary?> getDiagnosisByScanId(String scanId) =>
      getLatestDiagnosis('plt_01');
}
