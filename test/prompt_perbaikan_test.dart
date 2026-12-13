import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:mytimo/main.dart';
import 'package:mytimo/models/plant_model.dart';
import 'package:mytimo/models/treatment_model.dart';
import 'package:mytimo/providers/auth_provider.dart';
import 'package:mytimo/providers/dashboard_provider.dart';
import 'package:mytimo/providers/navigation_provider.dart';
import 'package:mytimo/providers/plant_provider.dart';
import 'package:mytimo/providers/scan_history_provider.dart';
import 'package:mytimo/providers/treatment_provider.dart';
import 'package:mytimo/screens/home/home_screen.dart';
import 'package:mytimo/screens/home/widgets/stats_summary_row.dart';
import 'package:mytimo/screens/main_navigation_screen.dart';
import 'package:mytimo/screens/monitor/monitor_screen.dart';
import 'package:mytimo/screens/monitoring/models/diagnosis_summary.dart';
import 'package:mytimo/screens/monitoring/models/monitoring_record_models.dart';
import 'package:mytimo/screens/monitoring/models/plant_summary.dart';
import 'package:mytimo/screens/monitoring/models/progress_trend.dart';
import 'package:mytimo/screens/monitoring/models/timeline_models.dart';
import 'package:mytimo/screens/monitoring/monitoring_dashboard_screen.dart';
import 'package:mytimo/screens/monitoring/recap_screen.dart';
import 'package:mytimo/screens/monitoring/repositories/monitoring_record_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/plant_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/diagnosis_repository_interface.dart';
import 'package:mytimo/screens/monitoring/timeline_screen.dart';
import 'package:mytimo/screens/monitoring/widgets/examination_detail_dialog.dart';
import 'package:mytimo/screens/plant_list/add_plant_screen.dart';
import 'package:mytimo/screens/plant_list/plant_list_screen.dart';
import 'package:mytimo/screens/scan/scan_history_detail_screen.dart';
import 'package:mytimo/screens/scan/scan_history_screen.dart';
import 'package:mytimo/services/recap_pdf_service.dart';
import 'package:mytimo/widgets/mytimo_bottom_nav.dart';

void main() {
  group('PROMPT PERBAIKAN MYTIMO Tests', () {
    testWidgets(
      '1. Filter Parah dihapus & digabung ke Perlu Rawat sesuai Home StatsSummaryRow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final plantProvider = PlantProvider();
        final expectedCareCount = plantProvider.countByFilter('Perlu Rawat');

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => AuthProvider()),
              ChangeNotifierProvider(create: (_) => DashboardProvider()),
              ChangeNotifierProvider(create: (_) => NavigationProvider()),
              ChangeNotifierProvider.value(value: plantProvider),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: Column(
                  children: [
                    StatsSummaryRow(),
                    Expanded(child: PlantListScreen()),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(expectedCareCount, equals(2));
        expect(find.text('Parah'), findsNothing);
        expect(find.text('$expectedCareCount'), findsWidgets);

        await tester.tap(find.text('Perlu Rawat').last);
        await tester.pumpAndSettle();

        expect(plantProvider.filteredPlants.length, equals(expectedCareCount));
        expect(find.text('Tomat Cherry Blok A'), findsOneWidget);
        expect(find.text('Tomat Mawar Bedeng 4'), findsOneWidget);
      },
    );

    testWidgets(
      '2, 3, 6. MonitorScreen langsung ke Monitoring Tanaman, dropdown mengupdate Scan Terakhir ringkas & buka detail',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final plantProvider = PlantProvider();
        final scanProvider = ScanHistoryProvider();
        final treatmentProvider = TreatmentProvider();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => AuthProvider()),
              ChangeNotifierProvider(create: (_) => DashboardProvider()),
              ChangeNotifierProvider(create: (_) => NavigationProvider()),
              ChangeNotifierProvider.value(value: plantProvider),
              ChangeNotifierProvider.value(value: scanProvider),
              ChangeNotifierProvider.value(value: treatmentProvider),
            ],
            child: const MaterialApp(home: MonitorScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Req 2: langsung ke Monitoring Tanaman dengan 4 kartu analisis & Scan Terakhir
        expect(find.byType(MonitoringDashboardScreen), findsOneWidget);
        expect(find.text('Monitoring Tanaman'), findsOneWidget);
        expect(find.text('Timeline'), findsOneWidget);
        expect(find.text('Perbandingan'), findsOneWidget);
        expect(find.text('Statistik'), findsOneWidget);
        expect(find.text('Rekap Laporan'), findsOneWidget);
        expect(find.text('Scan Terakhir'), findsOneWidget);

        // Req 6: tidak ada foto berukuran besar (height 160)
        final bigPhotoFinder = find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.constraints?.maxHeight == 160 &&
              w.constraints?.minHeight == 160,
        );
        expect(bigPhotoFinder, findsNothing);

        // Req 3: buka dropdown tanaman dan pilih Tomat Mawar Bedeng 4
        await tester.tap(find.text('TANAMAN YANG DIPANTAU'));
        await tester.pumpAndSettle();

        expect(find.text('PILIH TANAMAN LAIN'), findsOneWidget);
        expect(find.textContaining('pemeriksaan tersimpan'), findsWidgets);

        await tester.tap(find.text('Tomat Mawar Bedeng 4').last);
        await tester.pumpAndSettle();

        // Scan Terakhir harus mengikuti tanaman terpilih (Late Blight)
        expect(find.textContaining('Late Blight'), findsWidgets);

        // Tap Scan Terakhir card -> membuka halaman detail pemeriksaan
        await tester.tap(find.byIcon(Icons.chevron_right_rounded).last);
        await tester.pumpAndSettle();

        expect(find.byType(ScanHistoryDetailScreen), findsOneWidget);
        expect(find.textContaining('Late Blight'), findsWidgets);
      },
    );

    test(
      '4. Pemisahan data pribadi antar akun (Tiara vs Budi), data bawaan lengkap & terlindungi',
      () async {
        final plantProvider = PlantProvider();
        final scanProvider = ScanHistoryProvider();
        final treatmentProvider = TreatmentProvider();
        final recordRepo = InMemoryMonitoringRecordRepository();

        // Data bawaan lengkap untuk 4 tanaman: masing-masing memiliki scan, treatment, & monitoring
        expect(plantProvider.plants.length, equals(4));
        expect(scanProvider.items.length, equals(8));
        expect(treatmentProvider.plans.length, equals(4));
        for (final p in plantProvider.plants) {
          expect(
            scanProvider.countForPlant(plantId: p.id, plantName: p.name),
            greaterThanOrEqualTo(2),
          );
          expect(
            treatmentProvider.getPlansForPlant(plantId: p.id, plantName: p.name),
            isNotEmpty,
          );
          expect(await recordRepo.getRecords(p.id), isNotEmpty);
        }

        // Login Akun Tiara: data bawaan tetap tersedia + data pribadi masih kosong
        await plantProvider.syncUser('usr_tiara');
        await scanProvider.syncUser('usr_tiara');
        await treatmentProvider.syncUser('usr_tiara');
        recordRepo.setUserId('usr_tiara');

        expect(plantProvider.plants.length, equals(4));
        expect(scanProvider.items.length, equals(8));
        expect(treatmentProvider.plans.length, equals(4));
        expect((await recordRepo.getRecords('plt_01')).length, equals(2));

        // Tiara menambahkan data pribadinya sendiri
        const plantTiara = PlantModel(
          id: 'plt_tiara_1',
          name: 'Tomat Kebun Tiara',
          variety: 'Beef',
          hst: 14,
          location: 'Blok T1',
          status: 'Perlu Rawat',
          badgeText: 'Early Blight',
          imagePath: '',
        );
        plantProvider.addPlant(plantTiara);
        final tiaraScan = scanProvider.addScanResult(
          plantId: plantTiara.id,
          plantName: plantTiara.name,
          diseaseName: 'Early Blight',
          confidence: 91.0,
          status: 'Sedang',
          imageAsset: '',
        );
        treatmentProvider.createPlan(
          TreatmentPlan(
            id: 'trt_tiara_1',
            plantId: plantTiara.id,
            plantName: plantTiara.name,
            diseaseName: 'Early Blight',
            createdAt: DateTime(2026, 12, 1),
            targetDate: DateTime(2026, 12, 8),
            status: TreatmentStatus.sedangBerjalan,
            priority: TreatmentPriority.tinggi,
            steps: const [],
          ),
        );
        await recordRepo.createRecord(
          MonitoringRecord(
            id: 'rec_tiara_1',
            plantId: plantTiara.id,
            date: DateTime(2026, 12, 1),
            note: 'Catatan pribadi Tiara',
            status: RecordStatus.same,
            createdAt: DateTime(2026, 12, 1),
          ),
        );

        expect(plantProvider.plants.length, equals(5));
        expect(scanProvider.items.length, equals(9));
        expect(treatmentProvider.plans.length, equals(5));
        expect((await recordRepo.getRecords(plantTiara.id)).length, equals(1));

        // Data bawaan juga diizinkan untuk diubah/dihapus untuk pengujian
        expect(
          plantProvider.updatePlant(
            plantProvider.plants.firstWhere((p) => p.id == 'plt_01').copyWith(name: 'Tomat Cherry Uji'),
          ),
          isTrue,
        );
        expect(
          plantProvider.plants.any((p) => p.id == 'plt_01' && p.name == 'Tomat Cherry Uji'),
          isTrue,
        );
        // Kembalikan nama semula agar verifikasi di bawah konsisten
        expect(
          plantProvider.updatePlant(
            plantProvider.plants.firstWhere((p) => p.id == 'plt_01').copyWith(name: 'Tomat Cherry Blok A'),
          ),
          isTrue,
        );

        // Login Akun Budi -> data pribadi Tiara tidak boleh muncul; data bawaan tetap ada
        await plantProvider.syncUser('usr_budi');
        await scanProvider.syncUser('usr_budi');
        await treatmentProvider.syncUser('usr_budi');
        recordRepo.setUserId('usr_budi');

        expect(plantProvider.plants.length, equals(4));
        expect(plantProvider.plants.any((p) => p.id == plantTiara.id), isFalse);
        expect(scanProvider.items.length, equals(8));
        expect(scanProvider.items.any((s) => s.id == tiaraScan.id), isFalse);
        expect(treatmentProvider.plans.length, equals(4));
        expect(await recordRepo.getRecords(plantTiara.id), isEmpty);
        expect((await recordRepo.getRecords('plt_01')).length, equals(2));

        // Kembali ke Tiara -> data pribadinya masih tersimpan
        await plantProvider.syncUser('usr_tiara');
        await scanProvider.syncUser('usr_tiara');
        await treatmentProvider.syncUser('usr_tiara');
        recordRepo.setUserId('usr_tiara');

        expect(plantProvider.plants.any((p) => p.id == plantTiara.id), isTrue);
        expect(scanProvider.items.any((s) => s.id == tiaraScan.id), isTrue);
      },
    );

    testWidgets(
      'Tambahan Req 2 & 3. Filter Riwayat & Ringkasan Beranda dinamis sesuai data bawaan + pribadi',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final plantProvider = PlantProvider();
        final scanProvider = ScanHistoryProvider();
        await plantProvider.syncUser('usr_tiara_ui');
        await scanProvider.syncUser('usr_tiara_ui');

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => AuthProvider()),
              ChangeNotifierProvider(create: (_) => DashboardProvider()),
              ChangeNotifierProvider(create: (_) => NavigationProvider()),
              ChangeNotifierProvider.value(value: plantProvider),
              ChangeNotifierProvider.value(value: scanProvider),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: Column(
                  children: [
                    StatsSummaryRow(),
                    Expanded(child: ScanHistoryScreen(isEmbeddedInNav: true)),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Awal (bawaan): 4 tanaman, 8 scan (3 Early Blight, 1 Late Blight, 4 Daun Sehat)
        expect(find.text('Semua (8)'), findsOneWidget);
        expect(find.text('Early Blight (3)'), findsOneWidget);
        expect(find.text('Late Blight (1)'), findsOneWidget);
        expect(find.text('Daun Sehat (4)'), findsOneWidget);
        expect(find.text('4'), findsOneWidget); // Total Tanaman di StatsSummaryRow

        // Tambah 1 tanaman & 1 scan pribadi -> angka Beranda dan Filter Riwayat otomatis ikut berubah
        plantProvider.addPlant(
          const PlantModel(
            id: 'plt_tiara_ui',
            name: 'Tomat Pribadi Tiara',
            variety: 'Cherry',
            hst: 10,
            location: 'Blok U1',
            status: 'Perlu Rawat',
            badgeText: 'Late Blight',
            imagePath: '',
          ),
        );
        scanProvider.addScanResult(
          plantId: 'plt_tiara_ui',
          plantName: 'Tomat Pribadi Tiara',
          diseaseName: 'Late Blight',
          confidence: 93.0,
          status: 'Parah',
          imageAsset: '',
        );
        await tester.pumpAndSettle();

        expect(find.text('5'), findsOneWidget); // Total Tanaman = 5
        expect(find.text('Semua (9)'), findsOneWidget);
        expect(find.text('Late Blight (2)'), findsOneWidget);

        // Pencarian 'Tiara' -> angka filter kategori berubah sesuai hasil filter (Semua (1), Late Blight (1))
        await tester.enterText(find.byType(TextField), 'Tiara');
        await tester.pumpAndSettle();

        expect(find.text('Semua (1)'), findsOneWidget);
        expect(find.text('Early Blight (0)'), findsOneWidget);
        expect(find.text('Late Blight (1)'), findsOneWidget);
      },
    );

    testWidgets(
      '5. Menekan tab aktif dari halaman detail kembali ke root menu (Beranda, Tanaman, Pindai, Riwayat, Monitor)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final navProvider = NavigationProvider();
        final plantProvider = PlantProvider();
        final scanProvider = ScanHistoryProvider();
        final treatmentProvider = TreatmentProvider();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => AuthProvider()),
              ChangeNotifierProvider(create: (_) => DashboardProvider()),
              ChangeNotifierProvider.value(value: navProvider),
              ChangeNotifierProvider.value(value: plantProvider),
              ChangeNotifierProvider.value(value: scanProvider),
              ChangeNotifierProvider.value(value: treatmentProvider),
            ],
            child: const MaterialApp(home: MainNavigationScreen()),
          ),
        );
        await tester.pumpAndSettle();

        final navigator = Navigator.of(tester.element(find.byType(MainNavigationScreen)));

        // 1. Beranda detail (activeIndex: 0) -> tap Beranda
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(child: Text('Detail Beranda')),
              bottomNavigationBar: MyTimoBottomNav(activeIndex: 0),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Detail Beranda'), findsOneWidget);
        await tester.tap(find.text('Beranda').last);
        await tester.pumpAndSettle();
        expect(find.text('Detail Beranda'), findsNothing);
        expect(find.byType(HomeScreen), findsOneWidget);

        // 2. Tanaman detail -> tap Tanaman
        navProvider.setIndex(1);
        await tester.pumpAndSettle();
        navigator.push(
          MaterialPageRoute(builder: (_) => const AddPlantScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AddPlantScreen), findsOneWidget);
        await tester.tap(find.text('Tanaman').last);
        await tester.pumpAndSettle();
        expect(find.byType(AddPlantScreen), findsNothing);
        expect(find.byType(PlantListScreen), findsOneWidget);

        // 3. Riwayat detail -> tap Riwayat
        navProvider.setIndex(3);
        await tester.pumpAndSettle();
        navigator.push(
          MaterialPageRoute(
            builder: (_) => ScanHistoryDetailScreen(item: scanProvider.items.first),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ScanHistoryDetailScreen), findsOneWidget);
        await tester.tap(find.text('Riwayat').last);
        await tester.pumpAndSettle();
        expect(find.byType(ScanHistoryDetailScreen), findsNothing);
        expect(find.byType(ScanHistoryScreen), findsOneWidget);

        // 4. Monitor detail -> tap Monitor
        navProvider.setIndex(4);
        await tester.pumpAndSettle();
        navigator.push(
          MaterialPageRoute(
            builder: (_) => TimelineScreen(
              plantId: 'plt_01',
              plantRepository: const _SingleMockPlantRepo(),
              diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TimelineScreen), findsOneWidget);
        await tester.tap(find.text('Monitor').last);
        await tester.pumpAndSettle();
        expect(find.byType(TimelineScreen), findsNothing);
        expect(find.byType(MonitorScreen), findsOneWidget);

        // 5. Pindai detail (activeIndex: 2) -> tap Pindai pops detail & opens scanner sheet
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(child: Text('Detail Pindai')),
              bottomNavigationBar: MyTimoBottomNav(activeIndex: 2),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Detail Pindai'), findsOneWidget);
        await tester.tap(find.text('Pindai').last);
        await tester.pumpAndSettle();
        expect(find.text('Detail Pindai'), findsNothing);
        expect(find.text('Pemindaian Daun Tomat'), findsOneWidget);
      },
    );

    testWidgets(
      '7. Ketuk area kosong di luar input menyembunyikan fokus keyboard secara global',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(const MyTimoApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Masuk ke Akun Anda'));
        await tester.pumpAndSettle();

        final emailField = find.byType(TextFormField).first;
        await tester.tap(emailField);
        await tester.pump();
        final emailEditable = tester.state<EditableTextState>(
          find.byType(EditableText).first,
        );
        expect(emailEditable.widget.focusNode.hasFocus, isTrue);

        // Ketuk area kosong di bagian atas layar -> keyboard/fokus hilang
        await tester.tapAt(const Offset(200, 120));
        await tester.pump();
        expect(emailEditable.widget.focusNode.hasFocus, isFalse);

        // Ketuk field kedua -> perpindahan fokus input tetap berjalan normal
        await tester.tap(find.byType(TextFormField).at(1));
        await tester.pump();
        final passwordEditable = tester.state<EditableTextState>(
          find.byType(EditableText).at(1),
        );
        expect(passwordEditable.widget.focusNode.hasFocus, isTrue);
      },
    );

    testWidgets(
      '8. Tombol X di pojok kanan atas Detail Pemeriksaan menutup pop-up tanpa menghapus data',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = InMemoryMonitoringRecordRepository(delay: Duration.zero);
        final beforeRecords = await repo.getRecords('plant_cherry_a');

        final entry = TimelineEntry(
          diagnosis: DiagnosisSummary(
            scanId: 'scan_x_test',
            diseaseName: 'Early Blight',
            confidence: 0.91,
            date: DateTime(2026, 10, 6, 14, 20),
          ),
          sequenceNumber: 1,
          isFirst: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    showDialog<void>(
                      context: ctx,
                      builder: (_) => ExaminationDetailDialog(
                        plantId: 'plt_01',
                        entry: entry,
                        totalHistory: 1,
                      ),
                    );
                  },
                  child: const Text('Buka Dialog'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Dialog'));
        await tester.pumpAndSettle();

        expect(find.byType(ExaminationDetailDialog), findsOneWidget);
        expect(find.byKey(const Key('close_examination_detail_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('close_examination_detail_button')));
        await tester.pumpAndSettle();

        expect(find.byType(ExaminationDetailDialog), findsNothing);
        final afterRecords = await repo.getRecords('plant_cherry_a');
        expect(afterRecords.length, equals(beforeRecords.length));
      },
    );

    test(
      '9a. RecapPdfService menghasilkan file PDF valid sesuai data tanaman terpilih',
      () async {
        final summary = ProgressSummary(
          totalExaminations: 2,
          initialCondition: 'Early Blight',
          latestCondition: 'Sehat',
          detectedDiseases: const ['Early Blight'],
          overallTrend: ProgressTrend.improved,
        );
        final records = [
          MonitoringRecord(
            id: 'rec_pdf_1',
            plantId: 'plt_01',
            date: DateTime(2026, 10, 6, 10, 0),
            note: 'Daun bawah sudah bersih setelah pemangkasan.',
            status: RecordStatus.improved,
            conditionLabel: 'Sehat',
            createdAt: DateTime(2026, 10, 6, 10, 0),
          ),
        ];

        final bytes = await RecapPdfService.buildRecapPdfBytes(
          plantName: 'Tomat Cherry Blok A',
          ageHst: 63,
          summary: summary,
          records: records,
          generatedAt: DateTime(2026, 12, 13, 15, 0),
        );

        expect(bytes.length, greaterThan(500));
        expect(ascii.decode(bytes.take(5).toList()), equals('%PDF-'));
      },
    );

    testWidgets(
      '9b. Tombol Cetak Laporan Perkembangan (PDF) aktif dan menampilkan opsi Buka & Bagikan',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = InMemoryMonitoringRecordRepository(delay: Duration.zero);

        await tester.pumpWidget(
          MaterialApp(
            home: RecapScreen(
              plantId: 'plant_cherry_a',
              plantRepository: const _SingleMockPlantRepo(),
              diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
              recordRepository: repo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final pdfBtn = find.text('Cetak Laporan Perkembangan (PDF)');
        await tester.ensureVisible(pdfBtn);
        await tester.pumpAndSettle();
        await tester.tap(pdfBtn);
        await tester.pumpAndSettle();

        expect(find.text('Laporan PDF Tersimpan'), findsOneWidget);
        expect(find.text('Buka PDF'), findsOneWidget);
        expect(find.text('Bagikan PDF'), findsOneWidget);

        // Bersihkan file temp PDF yang terbentuk saat test non-Android
        final tempPdf = Directory.systemTemp
            .listSync()
            .whereType<File>()
            .where((f) => f.path.contains('rekap_'));
        for (final f in tempPdf) {
          if (f.existsSync()) f.deleteSync();
        }
      },
    );
  });
}

class _SingleMockPlantRepo implements PlantRepositoryInterface {
  const _SingleMockPlantRepo();

  @override
  Future<int> getPlantCount() async => 1;

  @override
  Future<List<PlantSummary>> getPlantSummaries() async => [
        const PlantSummary(
          id: 'plt_01',
          name: 'Tomat Cherry Blok A',
          isActive: true,
          scanCount: 4,
        ),
      ];
}
