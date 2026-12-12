import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mytimo/screens/monitoring/models/diagnosis_summary.dart';
import 'package:mytimo/screens/monitoring/models/progress_trend.dart';
import 'package:mytimo/screens/monitoring/models/timeline_models.dart';
import 'package:mytimo/screens/monitoring/repositories/diagnosis_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/plant_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/treatment_repository_interface.dart';
import 'package:mytimo/screens/monitoring/timeline_screen.dart';
import 'package:mytimo/screens/monitoring/widgets/examination_detail_dialog.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_sub_header.dart';
import 'helpers/phone_surface.dart';

void main() {
  // ---------------------------------------------------------------------------
  // 1. Unit Test – Logika Murni Timeline (timeline_models.dart)
  // ---------------------------------------------------------------------------
  group('1. Unit Test Logika Murni Timeline (timeline_models.dart)', () {
    final fixedNow = DateTime(2026, 10, 20, 10, 0);

    test('calculateAgeInHst menghitung hari setelah tanam dengan tepat', () {
      final planted63DaysAgo = fixedNow.subtract(const Duration(days: 63));
      expect(calculateAgeInHst(planted63DaysAgo, now: fixedNow), equals(63));

      final plantedToday = fixedNow;
      expect(calculateAgeInHst(plantedToday, now: fixedNow), equals(0));

      expect(calculateAgeInHst(null, now: fixedNow), isNull);
    });

    test('buildTimelineEntries menghitung sequenceNumber, trend, isFirst, '
        'previousDiagnosis, dan previousSequenceNumber dengan benar', () {
      final dNewest = DiagnosisSummary(
        scanId: 'scan_003',
        diseaseName: 'Sehat',
        confidence: 0.98,
        date: fixedNow.subtract(const Duration(days: 2)),
        note: 'Daun pulih normal',
      );
      final dMiddle = DiagnosisSummary(
        scanId: 'scan_002',
        diseaseName: 'Early Blight',
        confidence: 0.92,
        date: fixedNow.subtract(const Duration(days: 15)),
        note: 'Bercak berkurang',
      );
      final dOldest = DiagnosisSummary(
        scanId: 'scan_001',
        diseaseName: 'Early Blight',
        confidence: 0.95,
        date: fixedNow.subtract(const Duration(days: 40)),
        note: 'Bercak awal',
      );

      final treatments = {
        'scan_003': 'NPK',
        'scan_002': 'Fungisida',
      };

      final entries = buildTimelineEntries(
        [dNewest, dMiddle, dOldest],
        scanTreatments: treatments,
      );

      expect(entries.length, equals(3));

      // Entri 0 (terbaru): ke-3
      final e0 = entries[0];
      expect(e0.sequenceNumber, equals(3));
      expect(e0.trend, equals(ProgressTrend.improved)); // Early Blight -> Sehat
      expect(e0.isFirst, isFalse);
      expect(e0.note, equals('Daun pulih normal'));
      expect(e0.treatmentSummary, equals('NPK'));
      expect(e0.previousDiagnosis, equals(dMiddle)); // pembanding = ke-2
      expect(e0.previousSequenceNumber, equals(2));

      // Entri 1 (tengah): ke-2
      final e1 = entries[1];
      expect(e1.sequenceNumber, equals(2));
      expect(e1.trend, equals(ProgressTrend.same)); // sama-sama Early Blight
      expect(e1.isFirst, isFalse);
      expect(e1.previousDiagnosis, equals(dOldest)); // pembanding = ke-1
      expect(e1.previousSequenceNumber, equals(1));

      // Entri 2 (terlama): ke-1 — PEMERIKSAAN PERTAMA
      final e2 = entries[2];
      expect(e2.sequenceNumber, equals(1));
      expect(e2.trend, isNull);
      expect(e2.isFirst, isTrue);
      expect(e2.previousDiagnosis, isNull); // tidak ada sebelumnya
      expect(e2.previousSequenceNumber, isNull);
    });

    test('previousDiagnosis TIDAK berubah setelah filter periode (invarian terhadap filter)', () {
      final d1 = DiagnosisSummary(
        scanId: 's3',
        diseaseName: 'Sehat',
        confidence: 0.98,
        date: fixedNow.subtract(const Duration(days: 3)),
      );
      final d2 = DiagnosisSummary(
        scanId: 's2',
        diseaseName: 'Early Blight',
        confidence: 0.92,
        date: fixedNow.subtract(const Duration(days: 20)),
      );
      final d3 = DiagnosisSummary(
        scanId: 's1',
        diseaseName: 'Early Blight',
        confidence: 0.90,
        date: fixedNow.subtract(const Duration(days: 60)),
      );

      final allEntries = buildTimelineEntries([d1, d2, d3]);

      // Filter 7 Hari: hanya d1 (3 hari lalu) yang tampil
      final filter7 = filterEntriesByPeriod(allEntries, TimelinePeriod.week, now: fixedNow);
      expect(filter7.length, equals(1));

      // sequenceNumber dan trend tidak berubah
      expect(filter7.first.sequenceNumber, equals(3));
      expect(filter7.first.trend, equals(ProgressTrend.improved));

      // previousDiagnosis tetap menunjuk ke d2 (ke-2), meski d2 tidak masuk filter 7 hari
      expect(filter7.first.previousDiagnosis, equals(d2));
      expect(filter7.first.previousSequenceNumber, equals(2));
    });

    test('filterEntriesByPeriod memotong tampilan tanpa mengubah sequenceNumber, trend, dan previous',
        () {
      final d1 = DiagnosisSummary(
        scanId: 's3',
        diseaseName: 'Sehat',
        confidence: 0.98,
        date: fixedNow.subtract(const Duration(days: 3)),
      );
      final d2 = DiagnosisSummary(
        scanId: 's2',
        diseaseName: 'Early Blight',
        confidence: 0.92,
        date: fixedNow.subtract(const Duration(days: 20)),
      );
      final d3 = DiagnosisSummary(
        scanId: 's1',
        diseaseName: 'Early Blight',
        confidence: 0.90,
        date: fixedNow.subtract(const Duration(days: 60)),
      );

      final allEntries = buildTimelineEntries([d1, d2, d3]);

      // Filter 30 Hari -> d1 & d2
      final filter30 = filterEntriesByPeriod(allEntries, TimelinePeriod.month, now: fixedNow);
      expect(filter30.length, equals(2));
      expect(filter30[0].sequenceNumber, equals(3));
      expect(filter30[1].sequenceNumber, equals(2));

      // Filter 90 Hari -> semua 3
      final filter90 = filterEntriesByPeriod(allEntries, TimelinePeriod.quarter, now: fixedNow);
      expect(filter90.length, equals(3));

      // Filter Semua -> semua 3
      final filterAll = filterEntriesByPeriod(allEntries, TimelinePeriod.all, now: fixedNow);
      expect(filterAll.length, equals(3));
    });
  });

  // ---------------------------------------------------------------------------
  // 2. Widget Test – TimelineScreen (Halaman 28_Timeline_Kondisi)
  // ---------------------------------------------------------------------------
  group('2. Widget Test TimelineScreen (Halaman 28_Timeline_Kondisi)', () {
    final now = DateTime.now();

    final testHistories = {
      'plant_cherry_a': [
        DiagnosisSummary(
          scanId: 'scan_003',
          diseaseName: 'Sehat',
          confidence: 0.98,
          date: now.subtract(const Duration(days: 2)), // 2 hari lalu
          note: 'Pemulihan normal',
        ),
        DiagnosisSummary(
          scanId: 'scan_001',
          diseaseName: 'Early Blight',
          confidence: 0.94,
          date: now.subtract(const Duration(days: 40)), // 40 hari lalu
          note: 'Bercak awal',
        ),
      ],
      'plant_mawar_c': <DiagnosisSummary>[],
    };

    testWidgets('1. Render header, selektor tanaman (HST), filter chip, dan kartu timeline',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: TimelineScreen(
            plantId: 'plant_cherry_a',
            plantRepository: const MockPlantRepository(initialCount: 2, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(sampleHistories: testHistories, delay: Duration.zero),
            treatmentRepository: const MockTreatmentRepository(delay: Duration.zero),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verifikasi SubHeader
      expect(find.byType(MonitoringSubHeader), findsOneWidget);
      expect(find.text('Timeline Kondisi Tanaman'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      // Verifikasi Selektor Tanaman menampilkan umur HST
      expect(find.textContaining('Tomat Cherry Blok A (Umur'), findsOneWidget);

      // Verifikasi Filter Chips (30 Hari default aktif)
      expect(find.text('7 Hari'), findsOneWidget);
      expect(find.text('30 Hari'), findsOneWidget);
      expect(find.text('90 Hari'), findsOneWidget);
      expect(find.text('Semua'), findsOneWidget);

      // Pada 30 Hari, hanya ada 1 pemeriksaan (yang 2 hari lalu, yang 40 hari lalu terfilter)
      expect(find.text('1 Pemeriksaan'), findsOneWidget);
      expect(find.textContaining('Pemeriksaan ke-2: Sehat (98%)'), findsOneWidget);
      expect(find.text('Membaik'), findsOneWidget);
    });

    testWidgets('2. Interaktivitas filter chip mengubah jumlah entri yang tampil',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: TimelineScreen(
            plantId: 'plant_cherry_a',
            plantRepository: const MockPlantRepository(initialCount: 2, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(sampleHistories: testHistories, delay: Duration.zero),
            treatmentRepository: const MockTreatmentRepository(delay: Duration.zero),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Awalnya 30 Hari: 1 Pemeriksaan
      expect(find.text('1 Pemeriksaan'), findsOneWidget);

      // Tap chip 'Semua'
      await scrollAndTap(tester, find.text('Semua'));

      // Sekarang tampil 2 Pemeriksaan
      expect(find.text('2 Pemeriksaan'), findsOneWidget);
      expect(find.textContaining('Pemeriksaan ke-2: Sehat (98%)'), findsOneWidget);
      expect(find.textContaining('Pemeriksaan ke-1: Early Blight (94%)'), findsOneWidget);
      expect(find.text('Pemeriksaan pertama'), findsOneWidget);
    });

    testWidgets('3. Mode Pilih untuk Bandingkan (tombol nonaktif bila < 2, aktif bila 2, urutan lama-baru)',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      String? comparedPlant;
      String? scanA;
      String? scanB;

      await tester.pumpWidget(
        MaterialApp(
          home: TimelineScreen(
            plantId: 'plant_cherry_a',
            plantRepository: const MockPlantRepository(initialCount: 2, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(sampleHistories: testHistories, delay: Duration.zero),
            treatmentRepository: const MockTreatmentRepository(delay: Duration.zero),
            onOpenComparison: (pId, older, newer) {
              comparedPlant = pId;
              scanA = older;
              scanB = newer;
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Ubah filter ke 'Semua' agar kedua pemeriksaan (scan_003 dan scan_001) muncul
      await scrollAndTap(tester, find.text('Semua'));

      // Tap tombol 'Pilih untuk Bandingkan'
      await scrollAndTap(tester, find.text('Pilih untuk Bandingkan'));

      // Mode pilih aktif: tombol berubah jadi 'Batal', bottom action bar muncul
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Pilih 2 Pemeriksaan'), findsOneWidget);

      // Pilih kartu pertama (scan_003)
      await scrollAndTap(tester, find.textContaining('Pemeriksaan ke-2'));
      expect(find.text('Pilih 1 Pemeriksaan Lagi'), findsOneWidget);

      // Pilih kartu kedua (scan_001)
      await scrollAndTap(tester, find.textContaining('Pemeriksaan ke-1'));

      // Tombol aktif: 'Bandingkan 2 Pemeriksaan'
      expect(find.text('Bandingkan 2 Pemeriksaan'), findsOneWidget);

      // Eksekusi perbandingan
      await scrollAndTap(tester, find.text('Bandingkan 2 Pemeriksaan'));

      expect(comparedPlant, equals('plant_cherry_a'));
      // Urutan tanggal: scan_001 (40 hari lalu / lebih lama) = Titik A, scan_003 (2 hari lalu / lebih baru) = Titik B
      expect(scanA, equals('scan_001'));
      expect(scanB, equals('scan_003'));
    });

    testWidgets('4. State kosong tanaman tanpa riwayat pemeriksaan (0 pemeriksaan)',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      String? scannedPlant;

      await tester.pumpWidget(
        MaterialApp(
          home: TimelineScreen(
            plantId: 'plant_mawar_c',
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(sampleHistories: testHistories, delay: Duration.zero),
            treatmentRepository: const MockTreatmentRepository(delay: Duration.zero),
            onNavigateToScan: (pId) {
              scannedPlant = pId;
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Menampilkan empty state tanaman
      expect(find.text('Belum ada pemeriksaan'), findsOneWidget);
      expect(find.text('Pindai Tanaman'), findsOneWidget);

      // Tap 'Pindai Tanaman' memanggil callback
      await scrollAndTap(tester, find.text('Pindai Tanaman'));
      expect(scannedPlant, equals('plant_mawar_c'));
    });

    testWidgets(
        '5. Mengetuk kartu timeline (bukan mode pilih) membuka ExaminationDetailDialog',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: TimelineScreen(
            plantId: 'plant_cherry_a',
            plantRepository: const MockPlantRepository(initialCount: 2, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(sampleHistories: testHistories, delay: Duration.zero),
            treatmentRepository: const MockTreatmentRepository(delay: Duration.zero),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Ketuk kartu (ada 1 kartu tampil di filter 30 hari default: Pemeriksaan ke-2 Sehat)
      await scrollAndTap(tester, find.textContaining('Pemeriksaan ke-2: Sehat'));

      // Dialog harus muncul
      expect(find.byType(ExaminationDetailDialog), findsOneWidget);
      expect(find.text('Detail Pemeriksaan ke-2'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------------
  // 3. Widget Test – ExaminationDetailDialog (Halaman 28a_Detail_Pemeriksaan)
  // ---------------------------------------------------------------------------
  group('3. Widget Test ExaminationDetailDialog (28a_Detail_Pemeriksaan)', () {
    final fixedNow = DateTime(2026, 10, 20, 10, 0);

    final dOldest = DiagnosisSummary(
      scanId: 'scan_001',
      diseaseName: 'Early Blight',
      confidence: 0.94,
      date: fixedNow.subtract(const Duration(days: 40)),
      note: 'Bercak awal',
    );
    final dNewest = DiagnosisSummary(
      scanId: 'scan_003',
      diseaseName: 'Sehat',
      confidence: 0.98,
      date: fixedNow.subtract(const Duration(days: 2)),
      note: 'Pemulihan normal',
    );

    final entries = buildTimelineEntries([dNewest, dOldest]);
    // entries[0] = ke-2 (Sehat, Membaik), entries[1] = ke-1 (Early Blight, isFirst)

    Widget makeDialog(TimelineEntry entry, {
      void Function(String, String, String)? onOpenComparison,
      void Function(String)? onEnterSelectionMode,
      int totalHistory = 2,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () => showDialog(
                context: ctx,
                barrierDismissible: true,
                builder: (_) => ExaminationDetailDialog(
                  entry: entry,
                  plantId: 'plant_cherry_a',
                  totalHistory: totalHistory,
                  onOpenComparison: onOpenComparison,
                  onEnterSelectionModeWithEntry: onEnterSelectionMode,
                ),
              ),
              child: const Text('Buka Dialog'),
            ),
          ),
        ),
      );
    }

    testWidgets('1. Dialog menampilkan judul, tanggal, tabel detail, dan keterangan pembanding',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(makeDialog(entries[0]));
      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      // Judul dan tanggal
      expect(find.text('Detail Pemeriksaan ke-2'), findsOneWidget);

      // Tabel: Diagnosis, Confidence, Status validasi, Perubahan
      expect(find.text('Diagnosis'), findsOneWidget);
      expect(find.text('Sehat'), findsAtLeastNWidgets(1));
      expect(find.text('Confidence'), findsOneWidget);
      expect(find.text('98%'), findsOneWidget);
      expect(find.text('Status validasi'), findsOneWidget);
      expect(find.text('Valid'), findsOneWidget);
      expect(find.text('Perubahan'), findsOneWidget);
      expect(find.text('Membaik'), findsOneWidget);

      // Catatan ada (note = 'Pemulihan normal')
      expect(find.textContaining('Catatan:'), findsOneWidget);

      // Pembanding otomatis (ke-1 ada, karena ini bukan isFirst)
      expect(find.textContaining('Pemeriksaan ke-1'), findsAtLeastNWidgets(1));
    });

    testWidgets('2. Tombol "Bandingkan dengan Sebelumnya" memanggil onOpenComparison dengan urutan benar',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      String? capturedPlant;
      String? capturedOlder;
      String? capturedNewer;

      await tester.pumpWidget(makeDialog(
        entries[0], // ke-2 (terbaru: Sehat)
        onOpenComparison: (plantId, older, newer) {
          capturedPlant = plantId;
          capturedOlder = older;
          capturedNewer = newer;
        },
      ));

      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bandingkan dengan Sebelumnya'));
      await tester.pumpAndSettle();

      expect(capturedPlant, equals('plant_cherry_a'));
      // scan_001 (40 hari lalu) = lebih lama (Titik A), scan_003 (2 hari lalu) = lebih baru (Titik B)
      expect(capturedOlder, equals('scan_001'));
      expect(capturedNewer, equals('scan_003'));

      // Dialog sudah ditutup
      expect(find.byType(ExaminationDetailDialog), findsNothing);
    });

    testWidgets('3. Tombol "Bandingkan dengan Sebelumnya" nonaktif untuk pemeriksaan pertama (isFirst)',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      bool callbackCalled = false;

      await tester.pumpWidget(makeDialog(
        entries[1], // ke-1 (isFirst: true, previousDiagnosis: null)
        onOpenComparison: (_, _, _) => callbackCalled = true,
      ));

      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      // Tombol nonaktif: tap tidak memanggil callback
      await tester.tap(find.text('Bandingkan dengan Sebelumnya'));
      await tester.pumpAndSettle();

      expect(callbackCalled, isFalse);

      // "Belum ada pemeriksaan sebelumnya"
      expect(find.text('Belum ada pemeriksaan sebelumnya'), findsOneWidget);

      // "Pemeriksaan pertama" di baris Perubahan
      expect(find.text('Pemeriksaan pertama'), findsOneWidget);
    });

    testWidgets('4. "Pilih Pembanding Lain" menutup dialog dan memasukkan TimelineScreen ke mode pilih',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      String? enteredSelectionScanId;

      await tester.pumpWidget(makeDialog(
        entries[0],
        onEnterSelectionMode: (scanId) => enteredSelectionScanId = scanId,
      ));

      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pilih Pembanding Lain'));
      await tester.pumpAndSettle();

      // Dialog sudah tertutup
      expect(find.byType(ExaminationDetailDialog), findsNothing);
      // Callback dipanggil dengan scanId pemeriksaan ini (ke-2: scan_003)
      expect(enteredSelectionScanId, equals('scan_003'));
    });

    testWidgets('5. Baris Catatan tersembunyi bila note null; baris Penanganan tersembunyi bila null',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      // Diagnosis tanpa note dan tanpa treatment
      final dNoNote = DiagnosisSummary(
        scanId: 'scan_no_note',
        diseaseName: 'Sehat',
        confidence: 0.99,
        date: fixedNow.subtract(const Duration(days: 1)),
        note: null, // tidak ada catatan
      );
      final entryNoNote = buildTimelineEntries([dNoNote]).first;

      await tester.pumpWidget(makeDialog(entryNoNote, totalHistory: 1));
      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      // Tidak ada teks "Catatan:" karena note null
      expect(find.textContaining('Catatan:'), findsNothing);
      // Tidak ada teks "Penanganan:" karena treatmentSummary null
      expect(find.textContaining('Penanganan:'), findsNothing);
    });

    testWidgets('6. "Pilih Pembanding Lain" nonaktif bila riwayat < 2',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      bool callbackCalled = false;

      // Hanya 1 riwayat di total
      await tester.pumpWidget(makeDialog(
        entries[0],
        onEnterSelectionMode: (scanId) => callbackCalled = true,
        totalHistory: 1,
      ));

      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pilih Pembanding Lain'));
      await tester.pumpAndSettle();

      // Callback tidak dipanggil karena tombol nonaktif
      expect(callbackCalled, isFalse);
    });

    testWidgets(
        '7. Bebas overflow di layar 390x844 dan 320x568 untuk semua chip tren (Pemeriksaan pertama, Memburuk, Membaik, Tetap)',
        (WidgetTester tester) async {
      final dHealthy = DiagnosisSummary(
        scanId: 'scan_h',
        diseaseName: 'Sehat',
        confidence: 0.98,
        date: fixedNow.subtract(const Duration(days: 5)),
      );
      final dSick = DiagnosisSummary(
        scanId: 'scan_s',
        diseaseName: 'Early Blight',
        confidence: 0.91,
        date: fixedNow.subtract(const Duration(days: 1)),
      );
      final dSickSame = DiagnosisSummary(
        scanId: 'scan_s2',
        diseaseName: 'Late Blight',
        confidence: 0.89,
        date: fixedNow,
      );

      // Urutan newest-first: [ke-3 Tetap, ke-2 Memburuk, ke-1 Pemeriksaan pertama]
      final threeEntries = buildTimelineEntries([dSickSame, dSick, dHealthy]);
      // Tambah skenario Membaik: [ke-2 Membaik, ke-1 Pemeriksaan pertama]
      final improvedEntry = buildTimelineEntries([
        DiagnosisSummary(
          scanId: 'scan_h2',
          diseaseName: 'Sehat',
          confidence: 0.99,
          date: fixedNow,
        ),
        dSick,
      ]).first;

      final cases = <(String, TimelineEntry)>[
        ('Pemeriksaan pertama', threeEntries[2]),
        ('Memburuk', threeEntries[1]),
        ('Tetap', threeEntries[0]),
        ('Membaik', improvedEntry),
      ];

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      for (final size in const [Size(390, 844), Size(320, 568)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        for (final (chipLabel, entry) in cases) {
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              home: Scaffold(
                body: Builder(
                  builder: (ctx) => TextButton(
                    onPressed: () => showDialog(
                      context: ctx,
                      builder: (_) => ExaminationDetailDialog(
                        entry: entry,
                        plantId: 'plant_cherry_a',
                        totalHistory: 3,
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

          expect(find.text(chipLabel), findsOneWidget);
          expect(
            tester.takeException(),
            isNull,
            reason: 'Tidak boleh ada overflow pada $size untuk chip "$chipLabel"',
          );

          Navigator.of(tester.element(find.byType(ExaminationDetailDialog))).pop();
          await tester.pumpAndSettle();
        }
      }
    });
  });
}
