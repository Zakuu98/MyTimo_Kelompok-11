import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mytimo/screens/monitoring/models/diagnosis_summary.dart';
import 'package:mytimo/screens/monitoring/models/progress_trend.dart';
import 'package:mytimo/screens/monitoring/monitoring_dashboard_screen.dart';
import 'package:mytimo/screens/monitoring/repositories/diagnosis_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/plant_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/scan_count_repository_interface.dart';
import 'package:mytimo/screens/monitoring/widgets/feature_card.dart';
import 'package:mytimo/screens/monitoring/widgets/latest_examination_card.dart';
import 'helpers/phone_surface.dart';
import 'package:mytimo/screens/monitoring/widgets/progress_summary_card.dart';

void main() {
  group('ProgressTrend & resolveProgressTrend Unit Tests (Modul 4 - Monitoring Tanaman)', () {
    test('1. Skenario Membaik (improved): Dari terinfeksi menjadi sehat', () {
      final previous = DiagnosisSummary(
        scanId: 'scan_001',
        diseaseName: 'Early Blight',
        confidence: 0.94,
        date: DateTime(2026, 10, 6),
      );
      final latest = DiagnosisSummary(
        scanId: 'scan_002',
        diseaseName: 'Sehat',
        confidence: 0.98,
        date: DateTime(2026, 10, 14),
      );

      final trend = resolveProgressTrend(previous, latest);
      expect(trend, equals(ProgressTrend.improved));
      expect(trend.badgeLabel, equals('(Membaik)'));
      expect(trend.statusTitle, equals('Masa Pemulihan (Kondisi Membaik)'));
    });

    test('2. Skenario Memburuk (worsened): Dari sehat menjadi terinfeksi', () {
      final previous = DiagnosisSummary(
        scanId: 'scan_001',
        diseaseName: 'Healthy',
        confidence: 0.99,
        date: DateTime(2026, 10, 7),
      );
      final latest = DiagnosisSummary(
        scanId: 'scan_002',
        diseaseName: 'Late Blight',
        confidence: 0.95,
        date: DateTime(2026, 10, 15),
      );

      final trend = resolveProgressTrend(previous, latest);
      expect(trend, equals(ProgressTrend.worsened));
      expect(trend.badgeLabel, equals('(Memburuk)'));
      expect(trend.statusTitle, equals('Perlu Perhatian (Kondisi Memburuk)'));
    });

    test('3. Skenario Tetap (same): Nama penyakit sama persis (keduanya terinfeksi)', () {
      final previous = DiagnosisSummary(
        scanId: 'scan_001',
        diseaseName: 'Bacterial Spot',
        confidence: 0.88,
        date: DateTime(2026, 10, 8),
      );
      final latest = DiagnosisSummary(
        scanId: 'scan_002',
        diseaseName: 'Bacterial Spot',
        confidence: 0.91,
        date: DateTime(2026, 10, 12),
      );

      final trend = resolveProgressTrend(previous, latest);
      expect(trend, equals(ProgressTrend.same));
      expect(trend.badgeLabel, equals('(Tetap)'));
      expect(trend.statusTitle, equals('Kondisi Tetap'));
    });

    test('4. Skenario Tetap (same): Berbeda jenis penyakit tetapi tetap terinfeksi', () {
      final previous = DiagnosisSummary(
        scanId: 'scan_001',
        diseaseName: 'Early Blight',
        confidence: 0.90,
        date: DateTime(2026, 10, 5),
      );
      final latest = DiagnosisSummary(
        scanId: 'scan_002',
        diseaseName: 'Septoria Leaf Spot',
        confidence: 0.89,
        date: DateTime(2026, 10, 10),
      );

      final trend = resolveProgressTrend(previous, latest);
      expect(trend, equals(ProgressTrend.same));
      expect(trend.badgeLabel, equals('(Tetap)'));
      expect(trend.statusTitle, equals('Kondisi Tetap'));
    });

    test('5. Skenario Tetap (same): Dua kali pemeriksaan berturut-turut dengan status sehat', () {
      final previous = DiagnosisSummary(
        scanId: 'scan_001',
        diseaseName: 'Sehat',
        confidence: 0.97,
        date: DateTime(2026, 10, 1),
      );
      final latest = DiagnosisSummary(
        scanId: 'scan_002',
        diseaseName: 'Tanaman Sehat',
        confidence: 0.99,
        date: DateTime(2026, 10, 8),
      );

      final trend = resolveProgressTrend(previous, latest);
      expect(trend, equals(ProgressTrend.same));
      expect(trend.badgeLabel, equals('(Tetap)'));
      expect(trend.statusTitle, equals('Kondisi Tetap'));
    });

    test('6. isHealthy helper: Uji case-insensitivity, whitespace, dan daftar sinonim sehat', () {
      // Lowercase & Uppercase
      expect(isHealthy('sehat'), isTrue);
      expect(isHealthy('SEHAT'), isTrue);
      expect(isHealthy('healthy'), isTrue);
      expect(isHealthy('HEALTHY'), isTrue);

      // Whitespace handling
      expect(isHealthy('  Sehat  '), isTrue);
      expect(isHealthy('  healthy  '), isTrue);

      // Variasi label sinonim
      expect(isHealthy('Tanaman Sehat'), isTrue);
      expect(isHealthy('healthy plant'), isTrue);
      expect(isHealthy('Daun Sehat'), isTrue);

      // Bukan sehat (Terinfeksi)
      expect(isHealthy('Early Blight'), isFalse);
      expect(isHealthy('Late Blight'), isFalse);
      expect(isHealthy('Bacterial Spot'), isFalse);
      expect(isHealthy('Septoria Leaf Spot'), isFalse);
      expect(isHealthy('Tomato Yellow Leaf Curl Virus'), isFalse);
      expect(isHealthy(''), isFalse);
      expect(isHealthy('   '), isFalse);
    });
  });

  group('Halaman 27_Monitoring_Tanaman (Kondisi 4) Widget Tests', () {
    testWidgets('1. Menampilkan seluruh komponen Kondisi 4 (Multiple Diagnosis) dengan benar', (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: MonitoringDashboardScreen(
            plantRepository: const MockPlantRepository(initialCount: 2, delay: Duration.zero),
            scanCountRepository: const MockScanCountRepository(
              defaultScanCount: 2,
              delay: Duration.zero,
              sampleScanCounts: {
                'plant_cherry_a': 2,
                'plant_servo_b': 0,
                'plant_beef_b': 0,
              },
            ),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Verifikasi Status Perkembangan (ProgressSummaryCard)
      expect(find.byType(ProgressSummaryCard), findsOneWidget);
      expect(find.text('STATUS PERKEMBANGAN'), findsOneWidget);
      expect(find.text('Masa Pemulihan (Kondisi Membaik)'), findsOneWidget);
      expect(find.text('2 pemeriksaan • Terakhir: Sehat, sebelumnya: Early Blight'), findsOneWidget);

      // 2. Verifikasi 4 FeatureCard dan status aktifnya
      expect(find.byType(FeatureCard), findsNWidgets(4));
      expect(find.text('Timeline'), findsOneWidget);
      expect(find.text('Perbandingan'), findsOneWidget);
      expect(find.text('Bandingkan'), findsOneWidget); // Card Perbandingan aktif!
      expect(find.text('Statistik'), findsOneWidget);
      expect(find.text('Lihat Grafik'), findsOneWidget);
      expect(find.text('Rekap Laporan'), findsOneWidget);
      expect(find.text('Buka Rekap'), findsOneWidget);

      // Pastikan gembok tidak muncul pada kartu Perbandingan di Kondisi 4
      expect(find.byIcon(Icons.lock_rounded), findsNothing);

      // 3. Verifikasi Kartu Pemeriksaan Terbaru dengan badge status
      expect(find.byType(LatestExaminationCard), findsOneWidget);
      expect(find.text('(Membaik)'), findsOneWidget);
    });

    testWidgets('2. Interaktivitas tombol Perbandingan (onOpenComparison callback)', (WidgetTester tester) async {
      setPhoneSurface(tester);
      String? comparedPlantId;

      await tester.pumpWidget(
        MaterialApp(
          home: MonitoringDashboardScreen(
            plantRepository: const MockPlantRepository(initialCount: 2, delay: Duration.zero),
            scanCountRepository: const MockScanCountRepository(
              defaultScanCount: 2,
              delay: Duration.zero,
              sampleScanCounts: {
                'plant_cherry_a': 2,
              },
            ),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            onOpenComparison: (plantId) {
              comparedPlantId = plantId;
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap kartu Perbandingan
      await scrollAndTap(tester, find.text('Perbandingan'));

      expect(comparedPlantId, equals('plant_cherry_a'));
    });
  });
}
