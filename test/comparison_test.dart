import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mytimo/screens/monitoring/comparison_screen.dart';
import 'package:mytimo/screens/monitoring/models/comparison_models.dart';
import 'package:mytimo/screens/monitoring/models/diagnosis_summary.dart';
import 'package:mytimo/screens/monitoring/models/progress_trend.dart';
import 'package:mytimo/screens/monitoring/models/timeline_models.dart';
import 'package:mytimo/screens/monitoring/monitoring_dashboard_screen.dart';
import 'package:mytimo/screens/monitoring/repositories/diagnosis_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/plant_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/scan_count_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/treatment_repository_interface.dart';
import 'package:mytimo/screens/monitoring/timeline_screen.dart';
import 'package:mytimo/screens/monitoring/widgets/comparison_validation_view.dart';
import 'package:mytimo/screens/monitoring/widgets/examination_detail_dialog.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_sub_header.dart';
import 'helpers/phone_surface.dart';

void main() {
  // ---------------------------------------------------------------------------
  // 1. Unit Test – Logika Murni Perbandingan (comparison_models.dart)
  // ---------------------------------------------------------------------------
  group('1. Unit Test Logika Murni Perbandingan (comparison_models.dart)', () {
    final fixedNow = DateTime(2026, 10, 20, 10, 0);

    final scan1OldestHealthy = DiagnosisSummary(
      scanId: 'scan_1',
      diseaseName: 'Sehat',
      confidence: 0.97,
      date: fixedNow.subtract(const Duration(days: 40)),
    );
    final scan2MiddleInfected = DiagnosisSummary(
      scanId: 'scan_2',
      diseaseName: 'Late Blight',
      confidence: 0.87,
      date: fixedNow.subtract(const Duration(days: 10)),
    );
    final scan3NewestInfected = DiagnosisSummary(
      scanId: 'scan_3',
      diseaseName: 'Late Blight',
      confidence: 0.90,
      date: fixedNow.subtract(const Duration(days: 2)),
    );
    final scan4NewestHealthy = DiagnosisSummary(
      scanId: 'scan_4',
      diseaseName: 'Sehat',
      confidence: 0.98,
      date: fixedNow.subtract(const Duration(days: 1)),
    );

    test('resolveComparisonStatus mengembalikan kelima status dengan tepat', () {
      // 1. notEnoughData (0 dan 1 pemeriksaan)
      expect(
        resolveComparisonStatus(const [], null, null),
        equals(ComparisonStatus.notEnoughData),
      );
      expect(
        resolveComparisonStatus([scan1OldestHealthy], 'scan_1', null),
        equals(ComparisonStatus.notEnoughData),
      );

      final history = [scan3NewestInfected, scan2MiddleInfected, scan1OldestHealthy];

      // 2. notSamePlant (ID milik tanaman lain atau tidak dikenal)
      expect(
        resolveComparisonStatus(history, 'scan_lain', 'scan_3'),
        equals(ComparisonStatus.notSamePlant),
      );
      expect(
        resolveComparisonStatus(history, 'scan_1', 'scan_unknown'),
        equals(ComparisonStatus.notSamePlant),
      );

      // 3. missingDiagnosis (lewat parameter pendingDiagnosisScanIds & lewat diagnosis kosong)
      expect(
        resolveComparisonStatus(
          history,
          'scan_pending',
          'scan_3',
          pendingDiagnosisScanIds: const {'scan_pending'},
        ),
        equals(ComparisonStatus.missingDiagnosis),
      );
      final invalidDiag = DiagnosisSummary(
        scanId: 'scan_invalid',
        diseaseName: '',
        confidence: 0.0,
        date: fixedNow,
      );
      expect(
        resolveComparisonStatus([invalidDiag, scan1OldestHealthy], 'scan_invalid', 'scan_1'),
        equals(ComparisonStatus.missingDiagnosis),
      );

      // 4. sameExam (olderId == newerId)
      expect(
        resolveComparisonStatus(history, 'scan_2', 'scan_2'),
        equals(ComparisonStatus.sameExam),
      );

      // 5. ready (dua pemeriksaan valid berbeda milik tanaman yang sama)
      expect(
        resolveComparisonStatus(history, 'scan_1', 'scan_3'),
        equals(ComparisonStatus.ready),
      );
    });

    test('buildComparison mengurutkan berdasarkan TANGGAL (bukan urutan argumen)', () {
      final entries = buildTimelineEntries(
        [scan3NewestInfected, scan2MiddleInfected, scan1OldestHealthy],
      );

      // Argumen sengaja dibalik: scan_3 (lebih baru) dikirim lebih dulu
      final result = buildComparison(entries, 'scan_3', 'scan_1');
      expect(result, isNotNull);
      expect(result!.older.diagnosis.scanId, equals('scan_1'));
      expect(result.newer.diagnosis.scanId, equals('scan_3'));
      expect(result.older.sequenceNumber, equals(1));
      expect(result.newer.sequenceNumber, equals(3));
    });

    test('buildComparison menghitung tren membaik, memburuk, tetap untuk pasangan tidak berurutan',
        () {
      final entries = buildTimelineEntries([
        scan4NewestHealthy,
        scan3NewestInfected,
        scan2MiddleInfected,
        scan1OldestHealthy,
      ]);

      // Membaik (tidak berurutan: scan_2 Late Blight -> scan_4 Sehat, melewati scan_3)
      final improved = buildComparison(entries, 'scan_2', 'scan_4');
      expect(improved, isNotNull);
      expect(improved!.trend, equals(ProgressTrend.improved));
      expect(improved.olderHealthy, isFalse);
      expect(improved.newerHealthy, isTrue);

      // Memburuk (tidak berurutan: scan_1 Sehat -> scan_3 Late Blight, melewati scan_2)
      final worsened = buildComparison(entries, 'scan_1', 'scan_3');
      expect(worsened, isNotNull);
      expect(worsened!.trend, equals(ProgressTrend.worsened));
      expect(worsened.olderHealthy, isTrue);
      expect(worsened.newerHealthy, isFalse);

      // Tetap (berurutan maupun tidak: scan_2 Late Blight -> scan_3 Late Blight)
      final sameInfected = buildComparison(entries, 'scan_2', 'scan_3');
      expect(sameInfected, isNotNull);
      expect(sameInfected!.trend, equals(ProgressTrend.same));

      // Tetap sehat -> sehat (tidak berurutan: scan_1 Sehat -> scan_4 Sehat)
      final sameHealthy = buildComparison(entries, 'scan_1', 'scan_4');
      expect(sameHealthy, isNotNull);
      expect(sameHealthy!.trend, equals(ProgressTrend.same));
      expect(sameHealthy.olderHealthy, isTrue);
      expect(sameHealthy.newerHealthy, isTrue);
    });

    test('buildComparison mengisi treatmentAfterOlder dari pemeriksaan A atau null bila kosong', () {
      final entries = buildTimelineEntries(
        [scan3NewestInfected, scan2MiddleInfected, scan1OldestHealthy],
        scanTreatments: {
          'scan_2': 'Treatment: Semprot Mankozeb 2g/L',
          'scan_1': '   ', // kosong/whitespace -> harus jadi null
        },
      );

      final withTreatment = buildComparison(entries, 'scan_2', 'scan_3');
      expect(withTreatment!.treatmentAfterOlder, equals('Treatment: Semprot Mankozeb 2g/L'));

      final withoutTreatment = buildComparison(entries, 'scan_1', 'scan_3');
      expect(withoutTreatment!.treatmentAfterOlder, isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // 2. Widget Test – ComparisonScreen (Halaman 29_Perbandingan)
  // ---------------------------------------------------------------------------
  group('2. Widget Test ComparisonScreen (Halaman 29_Perbandingan)', () {
    final fixedNow = DateTime(2026, 10, 20, 10, 0);

    final romaHistory = [
      DiagnosisSummary(
        scanId: 'scan_roma_003',
        diseaseName: 'Late Blight',
        confidence: 0.90,
        date: fixedNow.subtract(const Duration(days: 2)), // Scan #3
      ),
      DiagnosisSummary(
        scanId: 'scan_roma_002',
        diseaseName: 'Late Blight',
        confidence: 0.87,
        date: fixedNow.subtract(const Duration(days: 10)), // Scan #2
      ),
      DiagnosisSummary(
        scanId: 'scan_roma_001',
        diseaseName: 'Sehat',
        confidence: 0.97,
        date: fixedNow.subtract(const Duration(days: 40)), // Scan #1
      ),
    ];

    final customHistories = {
      'plant_roma_b': romaHistory,
      'plant_servo_b': [
        DiagnosisSummary(
          scanId: 'scan_004',
          diseaseName: 'Bacterial Spot',
          confidence: 0.91,
          date: fixedNow.subtract(const Duration(days: 5)),
        ),
      ],
      'plant_mawar_c': <DiagnosisSummary>[],
    };

    const customTreatments = MockTreatmentRepository(
      delay: Duration.zero,
      sampleScanTreatments: {
        'scan_roma_002': 'Treatment: Semprot Mankozeb 2g/L',
        'scan_roma_001': null,
      },
    );

    testWidgets('1. Terbuka dengan default dua pemeriksaan terbaru (Scan #2 -> Scan #3)',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            plantId: 'plant_roma_b',
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(sampleHistories: customHistories, delay: Duration.zero),
            treatmentRepository: customTreatments,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Header
      expect(find.byType(MonitoringSubHeader), findsOneWidget);
      expect(find.text('Perbandingan Pemeriksaan'), findsOneWidget);

      // Default pemilih: Titik A = Scan #2, Titik B = Scan #3
      expect(find.text('TITIK A (SEBELUM)'), findsOneWidget);
      expect(find.text('TITIK B (SESUDAH)'), findsOneWidget);
      expect(find.textContaining('(Scan #2)'), findsOneWidget);
      expect(find.textContaining('(Scan #3)'), findsOneWidget);

      // Foto & Analisis tampil, tanpa tingkat keparahan/luas infeksi
      expect(find.text('Analisis Perubahan Kondisi'), findsOneWidget);
      expect(find.text('Late Blight 87%'), findsOneWidget);
      expect(find.text('Late Blight 90%'), findsOneWidget);
      expect(find.text('Tetap'), findsOneWidget);

      // Tindakan setelah Titik A (Scan #2) tampil
      expect(find.text('Tindakan setelah Titik A'), findsOneWidget);
      expect(find.text('Treatment: Semprot Mankozeb 2g/L'), findsOneWidget);

      // Tombol simpan tampil
      expect(find.text('Simpan ke Rekap Perkembangan'), findsOneWidget);
    });

    testWidgets(
        '2. Item di dropdown lain nonaktif & mengganti Titik A lebih baru dari B menukar keduanya',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            plantId: 'plant_roma_b',
            plantRepository: const MockPlantRepository(initialCount: 4),
            diagnosisRepository: MockDiagnosisRepository(sampleHistories: customHistories),
            treatmentRepository: customTreatments,
            initialOlderScanId: 'scan_roma_001', // Scan #1 (40 hari lalu)
            initialNewerScanId: 'scan_roma_002', // Scan #2 (10 hari lalu)
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Awalnya A = Scan #1, B = Scan #2
      expect(find.textContaining('(Scan #1)'), findsOneWidget);
      expect(find.textContaining('(Scan #2)'), findsOneWidget);

      // Buka dropdown Titik A
      await tester.tap(find.text('TITIK A (SEBELUM)'));
      await tester.pumpAndSettle();

      expect(find.text('PILIH TITIK A (SEBELUM)'), findsOneWidget);

      // Coba ketuk Scan #2 yang sedang terpilih di Titik B -> tidak bisa dipilih (tetap terbuka)
      await tester.tap(find.textContaining('(Scan #2) - Late Blight'));
      await tester.pumpAndSettle();
      expect(find.text('PILIH TITIK A (SEBELUM)'), findsOneWidget);

      // Pilih Scan #3 (2 hari lalu, lebih baru dari Titik B Scan #2!)
      await tester.tap(find.textContaining('(Scan #3) - Late Blight'));
      await tester.pumpAndSettle();

      // Harus otomatis tertukar sehingga Titik A = Scan #2 (lebih lama) dan Titik B = Scan #3 (lebih baru)
      expect(find.text('PILIH TITIK A (SEBELUM)'), findsNothing);
      expect(find.textContaining('(Scan #2)'), findsOneWidget);
      expect(find.textContaining('(Scan #3)'), findsOneWidget);
    });

    testWidgets('3. Baris Tindakan setelah Titik A tersembunyi bila kosong/null',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            plantId: 'plant_roma_b',
            plantRepository: const MockPlantRepository(initialCount: 4),
            diagnosisRepository: MockDiagnosisRepository(sampleHistories: customHistories),
            treatmentRepository: customTreatments,
            initialOlderScanId: 'scan_roma_001', // Scan #1 tidak punya treatment (null)
            initialNewerScanId: 'scan_roma_003',
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Analisis Perubahan Kondisi'), findsOneWidget);
      expect(find.text('Memburuk'), findsOneWidget);
      expect(find.text('Tindakan setelah Titik A'), findsNothing);
    });

    testWidgets('4. Tombol Simpan memanggil onSaveToRecap dengan id berurutan lama-baru',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      String? savedPlantId;
      String? savedOlderId;
      String? savedNewerId;
      ProgressTrend? savedTrend;

      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            plantId: 'plant_roma_b',
            plantRepository: const MockPlantRepository(initialCount: 4),
            diagnosisRepository: MockDiagnosisRepository(sampleHistories: customHistories),
            treatmentRepository: customTreatments,
            // Sengaja kirim terbalik (baru, lama)
            initialOlderScanId: 'scan_roma_003',
            initialNewerScanId: 'scan_roma_001',
            onSaveToRecap: (pId, older, newer, trend) {
              savedPlantId = pId;
              savedOlderId = older;
              savedNewerId = newer;
              savedTrend = trend;
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan ke Rekap Perkembangan'));
      await tester.pumpAndSettle();

      expect(savedPlantId, equals('plant_roma_b'));
      expect(savedOlderId, equals('scan_roma_001')); // lebih lama
      expect(savedNewerId, equals('scan_roma_003')); // lebih baru
      expect(savedTrend, equals(ProgressTrend.worsened));
    });

    testWidgets('5. Tampilan validasi notEnoughData (1 & 0 pemeriksaan) dan tombol Lakukan Pemeriksaan',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      String? navigatedPlantId;

      // Kasus 1 pemeriksaan (Servo)
      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            plantId: 'plant_servo_b',
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(
              sampleHistories: customHistories,
              delay: Duration.zero,
            ),
            onNavigateToScan: (pId) => navigatedPlantId = pId,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ComparisonValidationView), findsOneWidget);
      expect(find.text('Belum cukup data'), findsOneWidget);
      expect(
        find.textContaining('Tanaman ini baru memiliki satu riwayat pemeriksaan.'),
        findsOneWidget,
      );
      // Kartu pemilih tetap tampil bila ada 1 riwayat; tombol Simpan tersembunyi
      expect(find.text('TITIK A (SEBELUM)'), findsOneWidget);
      expect(find.text('Simpan ke Rekap Perkembangan'), findsNothing);

      await scrollAndTap(tester, find.text('Lakukan Pemeriksaan'));
      expect(navigatedPlantId, equals('plant_servo_b'));

      // Kasus 0 pemeriksaan (Mawar) — pakai key baru agar state ComparisonScreen diinisialisasi ulang
      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            key: UniqueKey(),
            plantId: 'plant_mawar_c',
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(
              sampleHistories: customHistories,
              delay: Duration.zero,
            ),
            onNavigateToScan: (pId) => navigatedPlantId = pId,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Tanaman ini belum memiliki riwayat pemeriksaan.'),
        findsOneWidget,
      );
      expect(find.text('TITIK A (SEBELUM)'), findsNothing);
    });

    testWidgets('6. Tampilan validasi notSamePlant dan reset ke default via Pilih Ulang Pemeriksaan',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            plantId: 'plant_roma_b',
            plantRepository: const MockPlantRepository(initialCount: 4),
            diagnosisRepository: MockDiagnosisRepository(sampleHistories: customHistories),
            initialOlderScanId: 'scan_dari_tanaman_lain',
            initialNewerScanId: 'scan_roma_003',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ComparisonValidationView), findsOneWidget);
      expect(find.text('Belum bisa dibandingkan'), findsOneWidget);
      expect(
        find.textContaining('Pilih dua pemeriksaan dari Tomat Roma Bedeng 2.'),
        findsOneWidget,
      );

      // Tap tombol "Pilih Ulang Pemeriksaan" -> kembali ke default A/B terbaru & status ready
      await tester.tap(find.text('Pilih Ulang Pemeriksaan'));
      await tester.pumpAndSettle();

      expect(find.byType(ComparisonValidationView), findsNothing);
      expect(find.text('Analisis Perubahan Kondisi'), findsOneWidget);
      expect(find.text('Simpan ke Rekap Perkembangan'), findsOneWidget);
    });

    testWidgets('7. Tampilan validasi missingDiagnosis dan tombol Lihat Pemeriksaan',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      String? openedScanId;
      final missingDate = DateTime(2026, 10, 18, 9, 0);

      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            plantId: 'plant_roma_b',
            plantRepository: const MockPlantRepository(initialCount: 4),
            diagnosisRepository: MockDiagnosisRepository(sampleHistories: customHistories),
            initialOlderScanId: 'scan_pending_01',
            initialNewerScanId: 'scan_roma_003',
            pendingDiagnosisScanIds: const {'scan_pending_01'},
            missingDiagnosisDate: missingDate,
            onOpenExamination: (scanId) => openedScanId = scanId,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ComparisonValidationView), findsOneWidget);
      expect(find.text('Diagnosis belum tersedia'), findsOneWidget);
      expect(find.textContaining('18 Okt 2026'), findsOneWidget);

      await tester.tap(find.text('Lihat Pemeriksaan'));
      await tester.pumpAndSettle();
      expect(openedScanId, equals('scan_pending_01'));
    });
  });

  // ---------------------------------------------------------------------------
  // 3. Integrasi Navigasi dari Dashboard, Timeline, & Dialog 28a
  // ---------------------------------------------------------------------------
  group('3. Navigasi Internal ke ComparisonScreen dari 3 Titik Masuk', () {
    testWidgets('a. Kartu Perbandingan di Dashboard membuka ComparisonScreen saat callback null',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: MonitoringDashboardScreen(
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            scanCountRepository: const MockScanCountRepository(
              defaultScanCount: 2,
              delay: Duration.zero,
              sampleScanCounts: {'plant_cherry_a': 2},
            ),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await scrollAndTap(tester, find.text('Perbandingan'));

      expect(find.byType(ComparisonScreen), findsOneWidget);
      expect(find.text('Perbandingan Pemeriksaan'), findsOneWidget);
      expect(find.text('Analisis Perubahan Kondisi'), findsOneWidget);
    });

    testWidgets('b. Mode pilih Timeline membuka ComparisonScreen saat callback null',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: TimelineScreen(
            plantId: 'plant_cherry_a',
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            treatmentRepository: const MockTreatmentRepository(delay: Duration.zero),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await scrollAndTap(tester, find.text('Semua'));
      await scrollAndTap(tester, find.text('Pilih untuk Bandingkan'));
      await scrollAndTap(tester, find.textContaining('Pemeriksaan ke-2'));
      await scrollAndTap(tester, find.textContaining('Pemeriksaan ke-1'));
      await scrollAndTap(tester, find.text('Bandingkan 2 Pemeriksaan'));

      expect(find.byType(ComparisonScreen), findsOneWidget);
      expect(find.text('Perbandingan Pemeriksaan'), findsOneWidget);
    });

    testWidgets('c. Tombol "Bandingkan dengan Sebelumnya" di Dialog 28a membuka ComparisonScreen',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      final fixedNow = DateTime(2026, 10, 20, 10, 0);
      final histories = {
        'plant_cherry_a': [
          DiagnosisSummary(
            scanId: 'scan_003',
            diseaseName: 'Sehat',
            confidence: 0.98,
            date: fixedNow.subtract(const Duration(days: 2)),
          ),
          DiagnosisSummary(
            scanId: 'scan_001',
            diseaseName: 'Early Blight',
            confidence: 0.94,
            date: fixedNow.subtract(const Duration(days: 40)),
          ),
        ],
      };
      final entries = buildTimelineEntries(histories['plant_cherry_a']!);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => TextButton(
                onPressed: () => showDialog(
                  context: ctx,
                  builder: (_) => ExaminationDetailDialog(
                    entry: entries.first,
                    plantId: 'plant_cherry_a',
                    totalHistory: 2,
                    diagnosisRepository: MockDiagnosisRepository(sampleHistories: histories),
                  ),
                ),
                child: const Text('Buka Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bandingkan dengan Sebelumnya'));
      await tester.pumpAndSettle();

      expect(find.byType(ComparisonScreen), findsOneWidget);
      expect(find.text('Analisis Perubahan Kondisi'), findsOneWidget);
    });
  });
}
