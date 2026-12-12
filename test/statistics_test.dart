import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mytimo/screens/monitoring/models/diagnosis_summary.dart';
import 'package:mytimo/screens/monitoring/models/statistics_models.dart';
import 'package:mytimo/screens/monitoring/monitoring_dashboard_screen.dart';
import 'package:mytimo/screens/monitoring/repositories/diagnosis_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/plant_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/scan_count_repository_interface.dart';
import 'package:mytimo/screens/monitoring/statistics_screen.dart';
import 'package:mytimo/screens/monitoring/widgets/date_range_picker_sheet.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_sub_header.dart';
import 'package:mytimo/screens/monitoring/widgets/trend_line_chart.dart';
import 'helpers/phone_surface.dart';

void main() {
  // ---------------------------------------------------------------------------
  // 1. Unit Test – Logika Murni Statistik (statistics_models.dart)
  // ---------------------------------------------------------------------------
  group('1. Unit Test Logika Murni Statistik (statistics_models.dart)', () {
    final fixedNow = DateTime(2026, 10, 30, 14, 0);

    test('diseaseDisplayLabel memetakan Sehat, nama lokal, dan fallback asli', () {
      expect(diseaseDisplayLabel('Sehat'), equals('Daun Sehat'));
      expect(diseaseDisplayLabel('Healthy'), equals('Daun Sehat'));
      expect(
        diseaseDisplayLabel('Early Blight'),
        equals('Bercak Kering (Early Blight)'),
      );
      expect(
        diseaseDisplayLabel('Late Blight'),
        equals('Hawar Daun (Late Blight)'),
      );
      expect(diseaseDisplayLabel('Penyakit Baru X'), equals('Penyakit Baru X'));
    });

    test('buildDiagnosisStatistics memenuhi invariant total, sehat+terinfeksi, dan 100%', () {
      final entries = [
        PlantDiagnosisEntry(
          plantId: 'p1',
          plantName: 'Tomat A',
          diagnosis: DiagnosisSummary(
            scanId: 's1',
            diseaseName: 'Sehat',
            confidence: 0.98,
            date: DateTime(2026, 10, 29, 10, 0),
          ),
        ),
        PlantDiagnosisEntry(
          plantId: 'p1',
          plantName: 'Tomat A',
          diagnosis: DiagnosisSummary(
            scanId: 's2',
            diseaseName: 'Early Blight',
            confidence: 0.90,
            date: DateTime(2026, 10, 20, 10, 0),
          ),
        ),
        PlantDiagnosisEntry(
          plantId: 'p2',
          plantName: 'Tomat B',
          diagnosis: DiagnosisSummary(
            scanId: 's3',
            diseaseName: 'Late Blight',
            confidence: 0.88,
            date: DateTime(2026, 10, 10, 10, 0),
          ),
        ),
      ];

      final range = defaultStatisticsRange(fixedNow);
      final stats = buildDiagnosisStatistics(entries, range);

      expect(stats.total, equals(3));
      expect(stats.healthyCount + stats.infectedCount, equals(stats.total));
      expect(stats.healthyCount, equals(1));
      expect(stats.infectedCount, equals(2));
      expect(stats.healthyPercent + stats.infectedPercent, equals(100));

      final sumShares = stats.distribution.fold<int>(0, (sum, s) => sum + s.count);
      expect(sumShares, equals(stats.total));
      expect(stats.distribution.any((d) => d.label == 'Daun Sehat' && d.isHealthy), isTrue);
    });

    test('buildDiagnosisStatistics total 0 aman tanpa pembagian nol dan bucket kosong tetap ada',
        () {
      final range = defaultStatisticsRange(fixedNow);
      final stats = buildDiagnosisStatistics(const [], range);

      expect(stats.total, equals(0));
      expect(stats.healthyCount, equals(0));
      expect(stats.infectedCount, equals(0));
      expect(stats.healthyPercent, equals(0));
      expect(stats.infectedPercent, equals(0));
      expect(stats.distribution, isEmpty);
      expect(stats.buckets.isNotEmpty, isTrue);
      expect(stats.buckets.every((b) => b.total == 0), isTrue);
    });

    test('filterEntriesByRange menyertakan hari awal dan akhir secara inklusif', () {
      final startDay = DateTime(2026, 10, 1, 15, 0); // jam diabaikan (mulai 00:00)
      final endDay = DateTime(2026, 10, 10, 8, 0); // inklusif sampai 23:59:59
      final range = DateRange(start: startDay, end: endDay);

      final beforeStart = PlantDiagnosisEntry(
        plantId: 'p1',
        plantName: 'Tomat A',
        diagnosis: DiagnosisSummary(
          scanId: 'before',
          diseaseName: 'Sehat',
          confidence: 0.9,
          date: DateTime(2026, 9, 30, 23, 59),
        ),
      );
      final onStartMorning = PlantDiagnosisEntry(
        plantId: 'p1',
        plantName: 'Tomat A',
        diagnosis: DiagnosisSummary(
          scanId: 'start_am',
          diseaseName: 'Sehat',
          confidence: 0.9,
          date: DateTime(2026, 10, 1, 0, 5),
        ),
      );
      final onEndNight = PlantDiagnosisEntry(
        plantId: 'p1',
        plantName: 'Tomat A',
        diagnosis: DiagnosisSummary(
          scanId: 'end_pm',
          diseaseName: 'Early Blight',
          confidence: 0.9,
          date: DateTime(2026, 10, 10, 23, 30),
        ),
      );
      final afterEnd = PlantDiagnosisEntry(
        plantId: 'p1',
        plantName: 'Tomat A',
        diagnosis: DiagnosisSummary(
          scanId: 'after',
          diseaseName: 'Sehat',
          confidence: 0.9,
          date: DateTime(2026, 10, 11, 0, 1),
        ),
      );

      final filtered = filterEntriesByRange(
        [beforeStart, onStartMorning, onEndNight, afterEnd],
        range,
      );

      expect(filtered.length, equals(2));
      expect(filtered.map((e) => e.diagnosis.scanId), containsAll(['start_am', 'end_pm']));
    });

    test('bucket mingguan (> 14 hari) dan harian (<= 14 hari) mempertahankan bucket kosong', () {
      // 1) Mingguan: 30 hari -> 4 minggu penuh + 1 sisa 2 hari = 5 bucket
      final range30 = defaultStatisticsRange(fixedNow);
      final stats30 = buildDiagnosisStatistics(const [], range30);
      expect(stats30.buckets.length, equals(5));
      expect(stats30.buckets.first.start, equals(range30.startOfDay));

      // 2) Harian: 10 hari (<= 14 hari) -> 10 bucket harian
      final range10 = DateRange(
        start: DateTime(2026, 10, 21),
        end: DateTime(2026, 10, 30),
      );
      final stats10 = buildDiagnosisStatistics(const [], range10);
      expect(stats10.buckets.length, equals(10));
    });

    test(
        'improved/worsened/same dihitung dari riwayat PENUH per tanaman & tidak berubah oleh filter',
        () {
      // Tanaman 1:
      // - 40 hari lalu (DI LUAR filter 7 hari): Early Blight (pemeriksaan ke-1 -> null)
      // - 2 hari lalu (DI DALAM filter 7 hari): Sehat (Early Blight -> Sehat = IMPROVED)
      // Tanaman 2:
      // - 20 hari lalu (DI LUAR filter 7 hari): Sehat (ke-1 -> null)
      // - 3 hari lalu (DI DALAM filter 7 hari): Late Blight (Sehat -> Late Blight = WORSENED)
      // - 1 hari lalu (DI DALAM filter 7 hari): Late Blight (Late Blight -> Late Blight = SAME)
      // Tanaman 3:
      // - 1 hari lalu (DI DALAM filter 7 hari): Early Blight (ke-1 tanaman 3 -> TIDAK dihitung)
      final allEntries = [
        PlantDiagnosisEntry(
          plantId: 'p1',
          plantName: 'Cherry',
          diagnosis: DiagnosisSummary(
            scanId: 'p1_1',
            diseaseName: 'Early Blight',
            confidence: 0.94,
            date: DateTime(2026, 9, 20, 10, 0),
          ),
        ),
        PlantDiagnosisEntry(
          plantId: 'p1',
          plantName: 'Cherry',
          diagnosis: DiagnosisSummary(
            scanId: 'p1_2',
            diseaseName: 'Sehat',
            confidence: 0.98,
            date: DateTime(2026, 10, 28, 10, 0),
          ),
        ),
        PlantDiagnosisEntry(
          plantId: 'p2',
          plantName: 'Roma',
          diagnosis: DiagnosisSummary(
            scanId: 'p2_1',
            diseaseName: 'Sehat',
            confidence: 0.97,
            date: DateTime(2026, 10, 10, 10, 0),
          ),
        ),
        PlantDiagnosisEntry(
          plantId: 'p2',
          plantName: 'Roma',
          diagnosis: DiagnosisSummary(
            scanId: 'p2_2',
            diseaseName: 'Late Blight',
            confidence: 0.87,
            date: DateTime(2026, 10, 27, 10, 0),
          ),
        ),
        PlantDiagnosisEntry(
          plantId: 'p2',
          plantName: 'Roma',
          diagnosis: DiagnosisSummary(
            scanId: 'p2_3',
            diseaseName: 'Late Blight',
            confidence: 0.90,
            date: DateTime(2026, 10, 29, 10, 0),
          ),
        ),
        PlantDiagnosisEntry(
          plantId: 'p3',
          plantName: 'Servo',
          diagnosis: DiagnosisSummary(
            scanId: 'p3_1',
            diseaseName: 'Early Blight',
            confidence: 0.91,
            date: DateTime(2026, 10, 29, 12, 0),
          ),
        ),
      ];

      // Filter hanya 7 hari terakhir (24 Okt - 30 Okt 2026)
      final range7 = DateRange(
        start: DateTime(2026, 10, 24),
        end: DateTime(2026, 10, 30),
      );
      final stats = buildDiagnosisStatistics(allEntries, range7);

      expect(stats.total, equals(4)); // p1_2, p2_2, p2_3, p3_1
      final totalImproved = stats.buckets.fold<int>(0, (s, b) => s + b.improved);
      final totalWorsened = stats.buckets.fold<int>(0, (s, b) => s + b.worsened);
      final totalSame = stats.buckets.fold<int>(0, (s, b) => s + b.same);

      expect(totalImproved, equals(1)); // p1_2 (p1_1 ada di luar filter tapi tetap dipakai!)
      expect(totalWorsened, equals(1)); // p2_2 (p2_1 ada di luar filter tapi tetap dipakai!)
      expect(totalSame, equals(1)); // p2_3
      // p3_1 (scan pertama Servo) tidak masuk di ketiganya
    });

    test('MockDiagnosisRepository.getAllDiagnoses memuat >= 4 scan dari >= 2 tanaman pada 30 hari',
        () async {
      final repo = MockDiagnosisRepository();
      final all = await repo.getAllDiagnoses();
      final range = defaultStatisticsRange(DateTime.now());
      final stats = buildDiagnosisStatistics(all, range);

      expect(stats.total, greaterThanOrEqualTo(4));
      final plantIds = filterEntriesByRange(all, range).map((e) => e.plantId).toSet();
      expect(plantIds.length, greaterThanOrEqualTo(2));
      final nonEmptyBuckets = stats.buckets.where((b) => b.total > 0).length;
      expect(nonEmptyBuckets, greaterThanOrEqualTo(3));
    });
  });

  // ---------------------------------------------------------------------------
  // 2. Widget Test – StatisticsScreen (Halaman 30_Statistik_Diagnosis)
  // ---------------------------------------------------------------------------
  group('2. Widget Test StatisticsScreen (Halaman 30_Statistik_Diagnosis)', () {
    final fixedNow = DateTime(2026, 10, 30, 14, 0);

    final sampleHistories = {
      'plant_cherry_a': [
        DiagnosisSummary(
          scanId: 'c2',
          diseaseName: 'Sehat',
          confidence: 0.98,
          date: fixedNow.subtract(const Duration(days: 2)), // 28 Okt
        ),
        DiagnosisSummary(
          scanId: 'c1',
          diseaseName: 'Early Blight',
          confidence: 0.94,
          date: fixedNow.subtract(const Duration(days: 19)), // 11 Okt
        ),
      ],
      'plant_roma_b': [
        DiagnosisSummary(
          scanId: 'r2',
          diseaseName: 'Late Blight',
          confidence: 0.90,
          date: fixedNow.subtract(const Duration(days: 3)), // 27 Okt
        ),
        DiagnosisSummary(
          scanId: 'r1',
          diseaseName: 'Sehat',
          confidence: 0.97,
          date: fixedNow.subtract(const Duration(days: 40)), // 20 Sep (di luar 30 hari)
        ),
      ],
    };

    testWidgets('1. Terbuka dengan rentang default & menampilkan kartu statistik',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: StatisticsScreen(
            diagnosisRepository: MockDiagnosisRepository(
              sampleHistories: sampleHistories,
              delay: Duration.zero,
            ),
            nowProvider: () => fixedNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MonitoringSubHeader), findsOneWidget);
      expect(find.text('Statistik Diagnosis'), findsOneWidget);
      expect(find.textContaining('Rentang:'), findsOneWidget);

      // Default 30 hari (1 Okt - 30 Okt): c2 (Sehat), c1 (Early Blight), r2 (Late Blight) = 3 scan
      expect(find.text('Total Scan'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Daun Sehat'), findsAtLeastNWidgets(1));
      expect(find.text('1 (33%)'), findsOneWidget);
      expect(find.text('Terinfeksi'), findsAtLeastNWidgets(1));
      expect(find.text('2 (67%)'), findsOneWidget);

      expect(find.text('Distribusi Penyakit Tomat'), findsOneWidget);
      expect(find.text('Tren Pemeriksaan Sehat per Minggu'), findsOneWidget);
      expect(find.text('% pemeriksaan yang terdeteksi sehat'), findsOneWidget);
      expect(find.byType(TrendLineChart), findsOneWidget);
      expect(
        find.textContaining('Minggu terakhir: 50% sehat (1 dari 2 pemeriksaan).'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Dihitung dari diagnosis yang tersimpan.'),
        findsOneWidget,
      );
    });

    testWidgets('2. Mengubah rentang tanggal menghitung ulang angka kartu & menampilkan Reset',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: StatisticsScreen(
            diagnosisRepository: MockDiagnosisRepository(
              sampleHistories: sampleHistories,
              delay: Duration.zero,
            ),
            nowProvider: () => fixedNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Awal 30 hari: 3 scan
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Reset'), findsNothing);

      // Perluas rentang ke 60 hari lewat helper yang diekspos untuk test
      final state = tester.state<StatisticsScreenState>(find.byType(StatisticsScreen));
      state.updateDateRange(
        DateRange(
          start: DateTime(2026, 9, 1),
          end: fixedNow,
        ),
      );
      await tester.pumpAndSettle();

      // Sekarang r1 (20 Sep, Sehat) ikut masuk -> Total 4, Daun Sehat 2 (50%), Terinfeksi 2 (50%)
      expect(find.text('4'), findsOneWidget);
      expect(find.text('2 (50%)'), findsNWidgets(2));
      expect(find.text('Reset'), findsOneWidget);
    });

    testWidgets('3. Mengetuk baris distribusi membuka detail dengan jumlah & persentase sama',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: StatisticsScreen(
            diagnosisRepository: MockDiagnosisRepository(
              sampleHistories: sampleHistories,
              delay: Duration.zero,
            ),
            nowProvider: () => fixedNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ketuk baris Bercak Kering (Early Blight) -> 33% (1)
      await scrollAndTap(tester, find.text('Bercak Kering (Early Blight)'));

      expect(find.text('Detail Bercak Kering (Early Blight)'), findsOneWidget);
      expect(find.text('1 pemeriksaan (33%)'), findsOneWidget);
      expect(find.textContaining('Tomat Cherry Blok A - 94%'), findsOneWidget);
    });

    testWidgets('4. Mengetuk batang trend (berisi & kosong) membuka detail bucket',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: StatisticsScreen(
            diagnosisRepository: MockDiagnosisRepository(
              sampleHistories: sampleHistories,
              delay: Duration.zero,
            ),
            nowProvider: () => fixedNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Range 30 hari mulai 1 Okt -> Bucket 1 (1 Okt) kosong, Bucket 4 (22-28 Okt) berisi 2 scan
      final bucket1Key = Key('trend_bucket_${DateTime(2026, 10, 1).toIso8601String()}');
      await scrollAndTap(tester, find.byKey(bucket1Key));

      expect(find.text('Belum ada pemeriksaan pada periode ini'), findsOneWidget);

      // Tutup bottom sheet
      Navigator.of(tester.element(find.text('Belum ada pemeriksaan pada periode ini'))).pop();
      await tester.pumpAndSettle();

      // Ketuk bucket ke-4 (22 Okt - 28 Okt: berisi c2 & r2, 1 membaik & 1 memburuk)
      final bucket4Key = Key('trend_bucket_${DateTime(2026, 10, 22).toIso8601String()}');
      await scrollAndTap(tester, find.byKey(bucket4Key));

      expect(find.text('Detail 22 Okt - 28 Okt'), findsOneWidget);
      expect(find.text('2 pemeriksaan (1 sehat, 1 terinfeksi)'), findsOneWidget);
      expect(find.text('Persentase sehat: 50%'), findsOneWidget);
      expect(find.text('1 membaik, 1 memburuk'), findsOneWidget);
    });

    testWidgets('5. State kosong muncul saat total == 0 di rentang maupun riwayat kosong total',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      // Kasus A: Riwayat ada, tetapi rentang kosong
      await tester.pumpWidget(
        MaterialApp(
          home: StatisticsScreen(
            diagnosisRepository: MockDiagnosisRepository(
              sampleHistories: sampleHistories,
              delay: Duration.zero,
            ),
            nowProvider: () => fixedNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final state = tester.state<StatisticsScreenState>(find.byType(StatisticsScreen));
      state.updateDateRange(
        DateRange(start: DateTime(2026, 10, 1), end: DateTime(2026, 10, 5)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada data diagnosis pada rentang ini'), findsOneWidget);
      expect(find.text('Ubah Rentang'), findsOneWidget);

      // Kasus B: Seluruh riwayat kosong (pakai key baru agar state diinisialisasi ulang)
      String? scanPlant;
      await tester.pumpWidget(
        MaterialApp(
          home: StatisticsScreen(
            key: UniqueKey(),
            diagnosisRepository: MockDiagnosisRepository(
              sampleHistories: const {},
              delay: Duration.zero,
            ),
            defaultPlantIdForScan: 'plant_cherry_a',
            onNavigateToScan: (pId) => scanPlant = pId,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada data diagnosis'), findsOneWidget);
      await scrollAndTap(tester, find.text('Pindai Tanaman'));
      expect(scanPlant, equals('plant_cherry_a'));
    });

    testWidgets('6. Kartu Statistik di Dashboard membuka StatisticsScreen saat callback null',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: MonitoringDashboardScreen(
            plantRepository: const MockPlantRepository(
              initialCount: 4,
              delay: Duration.zero,
            ),
            scanCountRepository: const MockScanCountRepository(
              defaultScanCount: 2,
              sampleScanCounts: {'plant_cherry_a': 2},
              delay: Duration.zero,
            ),
            diagnosisRepository: MockDiagnosisRepository(
              sampleHistories: sampleHistories,
              delay: Duration.zero,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await scrollAndTap(tester, find.text('Statistik'));

      expect(find.byType(StatisticsScreen), findsOneWidget);
      expect(find.text('Statistik Diagnosis'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------------
  // 3. Unit Test – Logika Kalender & Preset Rentang Tanggal
  // ---------------------------------------------------------------------------
  group('3. Unit Test Logika Kalender & Preset (statistics_models.dart)', () {
    final fixedNow = DateTime(2026, 11, 15, 14, 0);
    final earliest = DateTime(2026, 8, 10, 9, 30);

    test('rangeForPreset menghitung semua 5 preset dengan tepat', () {
      // week = 7 hari terakhir (9 Nov .. 15 Nov)
      final rWeek = rangeForPreset(RangePreset.week, fixedNow, earliest);
      expect(rWeek.startOfDay, equals(DateTime(2026, 11, 9)));
      expect(rWeek.dayCount, equals(7));

      // month = 30 hari terakhir (sama persis dengan defaultStatisticsRange)
      final rMonth = rangeForPreset(RangePreset.month, fixedNow, earliest);
      expect(rMonth, equals(defaultStatisticsRange(fixedNow)));
      expect(rMonth.dayCount, equals(30));

      // quarter = 90 hari terakhir
      final rQuarter = rangeForPreset(RangePreset.quarter, fixedNow, earliest);
      expect(rQuarter.dayCount, equals(90));

      // thisMonth = tanggal 1 bulan ini sampai hari ini (1 Nov .. 15 Nov)
      final rThisMonth = rangeForPreset(RangePreset.thisMonth, fixedNow, earliest);
      expect(rThisMonth.startOfDay, equals(DateTime(2026, 11, 1)));
      expect(rThisMonth.dayCount, equals(15));

      // all = earliestDiagnosisDate sampai hari ini (atau 1 tahun lalu jika null)
      final rAll = rangeForPreset(RangePreset.all, fixedNow, earliest);
      expect(rAll.startOfDay, equals(DateTime(2026, 8, 10)));

      final rAllNull = rangeForPreset(RangePreset.all, fixedNow, null);
      expect(rAllNull.startOfDay, equals(DateTime(2025, 11, 15)));
    });

    test('detectPreset mengembalikan preset cocok atau null untuk rentang custom', () {
      for (final preset in RangePreset.values) {
        final range = rangeForPreset(preset, fixedNow, earliest);
        expect(detectPreset(range, fixedNow, earliest), equals(preset));
      }

      final custom = DateRange(
        start: DateTime(2026, 10, 5),
        end: DateTime(2026, 10, 12),
      );
      expect(detectPreset(custom, fixedNow, earliest), isNull);
    });

    test('buildMonthGrid menghasilkan offset Senin, panjang kelipatan 7, dan hari kabisat', () {
      // November 2026: 1 Nov 2026 adalah Minggu -> 6 sel kosong (Sen-Sab), 30 hari
      final nov2026 = buildMonthGrid(2026, 11);
      expect(nov2026.length % 7, equals(0));
      expect(nov2026.take(6).every((c) => c == null), isTrue);
      expect(nov2026[6], equals(DateTime(2026, 11, 1)));
      final novDays = nov2026.whereType<DateTime>().toList();
      expect(novDays.length, equals(30));
      expect(novDays.last, equals(DateTime(2026, 11, 30)));

      // Februari 2024 (tahun kabisat): 29 hari, panjang kelipatan 7
      final feb2024 = buildMonthGrid(2024, 2);
      expect(feb2024.length % 7, equals(0));
      expect(feb2024.whereType<DateTime>().length, equals(29));

      // Februari 2026 (bukan tahun kabisat): 28 hari, panjang kelipatan 7
      final feb2026 = buildMonthGrid(2026, 2);
      expect(feb2026.length % 7, equals(0));
      expect(feb2026.whereType<DateTime>().length, equals(28));
    });

    test('applyDayTap menangani seluruh cabang pemilihan tanggal & rentang satu hari', () {
      // 1. Belum ada start -> start = day, end = null
      final s1 = applyDayTap(const RangeSelection(), DateTime(2026, 11, 10, 15, 0));
      expect(s1.start, equals(DateTime(2026, 11, 10)));
      expect(s1.end, isNull);

      // 2. Ada start, ketuk hari sebelumnya -> start diganti, end tetap null
      final s2 = applyDayTap(s1, DateTime(2026, 11, 5));
      expect(s2.start, equals(DateTime(2026, 11, 5)));
      expect(s2.end, isNull);

      // 3. Ada start tanpa end, ketuk hari sesudahnya -> end terisi
      final s3 = applyDayTap(s2, DateTime(2026, 11, 12));
      expect(s3.start, equals(DateTime(2026, 11, 5)));
      expect(s3.end, equals(DateTime(2026, 11, 12)));

      // 4. Sudah ada start dan end -> reset ke start baru, end = null
      final s4 = applyDayTap(s3, DateTime(2026, 11, 8));
      expect(s4.start, equals(DateTime(2026, 11, 8)));
      expect(s4.end, isNull);

      // 5. Ketuk hari sama dengan start -> rentang satu hari (start == end)
      final s5 = applyDayTap(s4, DateTime(2026, 11, 8, 22, 0));
      expect(s5.start, equals(DateTime(2026, 11, 8)));
      expect(s5.end, equals(DateTime(2026, 11, 8)));
    });

    test('daysWithData menghapus jam dan menggabungkan entri di hari yang sama', () {
      final entries = [
        PlantDiagnosisEntry(
          plantId: 'p1',
          plantName: 'Tomat A',
          diagnosis: DiagnosisSummary(
            scanId: 's1',
            diseaseName: 'Sehat',
            confidence: 0.98,
            date: DateTime(2026, 11, 2, 8, 15),
          ),
        ),
        PlantDiagnosisEntry(
          plantId: 'p2',
          plantName: 'Tomat B',
          diagnosis: DiagnosisSummary(
            scanId: 's2',
            diseaseName: 'Early Blight',
            confidence: 0.90,
            date: DateTime(2026, 11, 2, 17, 45),
          ),
        ),
        PlantDiagnosisEntry(
          plantId: 'p1',
          plantName: 'Tomat A',
          diagnosis: DiagnosisSummary(
            scanId: 's3',
            diseaseName: 'Sehat',
            confidence: 0.99,
            date: DateTime(2026, 11, 5, 11, 0),
          ),
        ),
      ];

      final days = daysWithData(entries);
      expect(days.length, equals(2));
      expect(
        days,
        containsAll([DateTime(2026, 11, 2), DateTime(2026, 11, 5)]),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 4. Widget Test – DateRangePickerSheet (Bottom Sheet Kustom)
  // ---------------------------------------------------------------------------
  group('4. Widget Test DateRangePickerSheet & Integrasi StatisticsScreen', () {
    final fixedNow = DateTime(2026, 11, 15, 14, 0);
    final earliest = DateTime(2026, 9, 1);

    Widget makeSheetHost({
      required DateRange initialRange,
      ValueChanged<DateRange>? onApply,
      VoidCallback? onDismissed,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () async {
                final res = await showModalBottomSheet<DateRange>(
                  context: ctx,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => DateRangePickerSheet(
                    initialRange: initialRange,
                    now: fixedNow,
                    earliestDiagnosisDate: earliest,
                    daysWithData: {
                      DateTime(2026, 11, 10),
                      DateTime(2026, 11, 14),
                    },
                    onApply: onApply,
                  ),
                );
                if (res == null) {
                  onDismissed?.call();
                }
              },
              child: const Text('Buka Sheet'),
            ),
          ),
        ),
      );
    }

    testWidgets('1. Mengetuk chip 7 Hari mengisi kedua kolom dan mengaktifkan Terapkan',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      DateRange? appliedRange;
      await tester.pumpWidget(
        makeSheetHost(
          initialRange: defaultStatisticsRange(fixedNow),
          onApply: (r) => appliedRange = r,
        ),
      );

      await tester.tap(find.text('Buka Sheet'));
      await tester.pumpAndSettle();

      // Ketuk chip 7 Hari -> 09 Nov 2026 .. 15 Nov 2026
      await tester.tap(find.text('7 Hari'));
      await tester.pumpAndSettle();

      expect(find.text('09 Nov 2026'), findsOneWidget);
      expect(find.text('15 Nov 2026'), findsOneWidget);

      // Chip 7 Hari aktif (memiliki gradient hijau)
      final chipBox = tester
          .widget<Container>(find.byKey(const ValueKey('preset_chip_week')))
          .decoration as BoxDecoration;
      expect(chipBox.gradient, isNotNull);

      // Ketuk Terapkan -> memanggil onApply dengan rentang 7 hari dan menutup sheet
      await tester.ensureVisible(find.text('Terapkan'));
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(appliedRange, isNotNull);
      expect(appliedRange!.startOfDay, equals(DateTime(2026, 11, 9)));
      expect(find.byType(DateRangePickerSheet), findsNothing);
    });

    testWidgets(
        '2. Memilih tanggal manual mematikan chip, Terapkan nonaktif saat end kosong, dan tanggal setelah hari ini nonaktif',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      DateRange? appliedRange;
      await tester.pumpWidget(
        makeSheetHost(
          initialRange: defaultStatisticsRange(fixedNow),
          onApply: (r) => appliedRange = r,
        ),
      );

      await tester.tap(find.text('Buka Sheet'));
      await tester.pumpAndSettle();

      // Awalnya chip 30 Hari aktif
      var monthBox = tester
          .widget<Container>(find.byKey(const ValueKey('preset_chip_month')))
          .decoration as BoxDecoration;
      expect(monthBox.gradient, isNotNull);

      // Ketuk tanggal 10 November 2026 (start baru, end = null)
      await tester.tap(find.bySemanticsLabel('10 November 2026'));
      await tester.pumpAndSettle();

      // Semua chip nonaktif, kolom Sampai menampilkan 'Pilih tanggal'
      monthBox = tester
          .widget<Container>(find.byKey(const ValueKey('preset_chip_month')))
          .decoration as BoxDecoration;
      expect(monthBox.gradient, isNull);
      expect(find.text('10 Nov 2026'), findsOneWidget);
      expect(find.text('Pilih tanggal'), findsOneWidget);

      // Terapkan nonaktif saat end kosong -> ketuk tidak menutup sheet atau memanggil onApply
      await tester.ensureVisible(find.text('Terapkan'));
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(appliedRange, isNull);
      expect(find.byType(DateRangePickerSheet), findsOneWidget);

      // Coba ketuk tanggal 20 November 2026 (setelah fixedNow 15 Nov) -> tidak bisa dipilih!
      await tester.tap(find.bySemanticsLabel('20 November 2026'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih tanggal'), findsOneWidget);

      // Pilih tanggal 14 November 2026 (valid, >= start) -> end terisi & Terapkan aktif
      await tester.tap(find.bySemanticsLabel('14 November 2026'));
      await tester.pumpAndSettle();
      expect(find.text('14 Nov 2026'), findsOneWidget);

      await tester.ensureVisible(find.text('Terapkan'));
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(appliedRange, isNotNull);
      expect(appliedRange!.startOfDay, equals(DateTime(2026, 11, 10)));
      expect(
        DateTime(appliedRange!.end.year, appliedRange!.end.month, appliedRange!.end.day),
        equals(DateTime(2026, 11, 14)),
      );
    });

    testWidgets('3. Batal menutup sheet tanpa mengubah rentang StatisticsScreen',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      final histories = {
        'plant_cherry_a': [
          DiagnosisSummary(
            scanId: 'c1',
            diseaseName: 'Sehat',
            confidence: 0.98,
            date: fixedNow.subtract(const Duration(days: 2)),
          ),
        ],
      };

      await tester.pumpWidget(
        MaterialApp(
          home: StatisticsScreen(
            diagnosisRepository: MockDiagnosisRepository(
              sampleHistories: histories,
              delay: Duration.zero,
            ),
            nowProvider: () => fixedNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Buka bottom sheet dari tombol "Ubah" di StatisticsScreen
      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();

      expect(find.byType(DateRangePickerSheet), findsOneWidget);
      expect(find.text('November 2026'), findsOneWidget);

      // Pilih chip 7 Hari lalu tekan Batal -> tidak mengubah rentang StatisticsScreen
      await tester.tap(find.text('7 Hari'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Batal'));
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.byType(DateRangePickerSheet), findsNothing);
      // Tombol Reset tetap tidak muncul karena rentang masih default 30 hari
      expect(find.text('Reset'), findsNothing);
    });
  });

  // ---------------------------------------------------------------------------
  // 5. Unit Test – Fungsi Murni Grafik Garis & Keterangan (statistics_models.dart)
  // ---------------------------------------------------------------------------
  group('5. Unit Test Grafik Garis Tren (statistics_models.dart)', () {
    TrendBucket makeBucket(int day, {required int total, required int healthy}) {
      return TrendBucket(
        start: DateTime(2026, 11, day),
        end: DateTime(2026, 11, day, 23, 59, 59, 999),
        total: total,
        healthy: healthy,
        infected: total - healthy,
        improved: 0,
        worsened: 0,
        same: 0,
        entries: const [],
      );
    }

    test('TrendBucket.healthyRatio dan healthyPercent menghitung tepat termasuk total 0', () {
      final empty = makeBucket(1, total: 0, healthy: 0);
      expect(empty.healthyRatio, isNull);
      expect(empty.healthyPercent, isNull);

      final oneOfThree = makeBucket(2, total: 3, healthy: 1);
      expect(oneOfThree.healthyRatio, closeTo(1 / 3, 1e-9));
      expect(oneOfThree.healthyPercent, equals(33));

      final twoOfTwo = makeBucket(3, total: 2, healthy: 2);
      expect(twoOfTwo.healthyRatio, equals(1.0));
      expect(twoOfTwo.healthyPercent, equals(100));
    });

    test('lastDataBucket melewati bucket kosong di ujung & null bila semua kosong', () {
      expect(
        lastDataBucket([makeBucket(1, total: 0, healthy: 0)]),
        isNull,
      );

      final b1 = makeBucket(1, total: 2, healthy: 1);
      final b2Empty = makeBucket(8, total: 0, healthy: 0);
      final last = lastDataBucket([b1, b2Empty]);
      expect(last, equals(b1));
    });

    test('healthyPercentChange menghitung naik, turun, sama, dan null (< 2 berdata)', () {
      // < 2 bucket berdata -> null
      expect(healthyPercentChange([makeBucket(1, total: 2, healthy: 1)]), isNull);
      expect(
        healthyPercentChange([
          makeBucket(1, total: 2, healthy: 1),
          makeBucket(8, total: 0, healthy: 0),
        ]),
        isNull,
      );

      // Naik: 0% -> 50% (+50)
      expect(
        healthyPercentChange([
          makeBucket(1, total: 2, healthy: 0),
          makeBucket(8, total: 0, healthy: 0),
          makeBucket(15, total: 2, healthy: 1),
        ]),
        equals(50),
      );

      // Turun: 100% -> 33% (-67)
      expect(
        healthyPercentChange([
          makeBucket(1, total: 2, healthy: 2),
          makeBucket(8, total: 3, healthy: 1),
        ]),
        equals(-67),
      );

      // Sama: 50% -> 50% (0)
      expect(
        healthyPercentChange([
          makeBucket(1, total: 2, healthy: 1),
          makeBucket(8, total: 4, healthy: 2),
        ]),
        equals(0),
      );
    });

    test('trendCaption menghasilkan kalimat akurat untuk 0, 1, dan >= 2 bucket berdata', () {
      // 0 berdata
      expect(
        trendCaption([makeBucket(1, total: 0, healthy: 0)]),
        equals('Belum ada data pada rentang ini.'),
      );

      // 1 berdata
      expect(
        trendCaption([makeBucket(1, total: 3, healthy: 1)]),
        equals(
          'Minggu terakhir: 33% sehat (1 dari 3 pemeriksaan). Dihitung dari diagnosis yang tersimpan.',
        ),
      );

      // >= 2 berdata (Naik)
      expect(
        trendCaption([
          makeBucket(1, total: 3, healthy: 1), // 33%
          makeBucket(8, total: 2, healthy: 2), // 100% -> +67
        ]),
        equals(
          'Minggu terakhir: 100% sehat (2 dari 2 pemeriksaan). Naik 67 poin dibanding sebelumnya. Dihitung dari diagnosis yang tersimpan.',
        ),
      );

      // >= 2 berdata (Turun)
      expect(
        trendCaption([
          makeBucket(1, total: 2, healthy: 2), // 100%
          makeBucket(8, total: 2, healthy: 1), // 50% -> -50
        ]),
        equals(
          'Minggu terakhir: 50% sehat (1 dari 2 pemeriksaan). Turun 50 poin dibanding sebelumnya. Dihitung dari diagnosis yang tersimpan.',
        ),
      );

      // >= 2 berdata (Sama)
      expect(
        trendCaption([
          makeBucket(1, total: 2, healthy: 1), // 50%
          makeBucket(8, total: 4, healthy: 2), // 50% -> 0
        ]),
        equals(
          'Minggu terakhir: 50% sehat (2 dari 4 pemeriksaan). Sama seperti sebelumnya. Dihitung dari diagnosis yang tersimpan.',
        ),
      );
    });

    test('buildLineSegments memutus garis pada bucket kosong dan mempertahankan titik berdiri sendiri',
        () {
      final buckets = [
        makeBucket(1, total: 2, healthy: 1), // index 0
        makeBucket(8, total: 3, healthy: 2), // index 1
        makeBucket(15, total: 0, healthy: 0), // index 2 (kosong -> putus!)
        makeBucket(22, total: 1, healthy: 1), // index 3 (titik berdiri sendiri!)
        makeBucket(29, total: 0, healthy: 0), // index 4 (kosong -> putus!)
        makeBucket(30, total: 2, healthy: 2), // index 5
      ];

      final segments = buildLineSegments(buckets);
      expect(segments, equals([[0, 1], [3], [5]]));
      expect(buildLineSegments([makeBucket(1, total: 0, healthy: 0)]), isEmpty);
    });
  });
}
