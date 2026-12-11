import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mytimo/screens/monitoring/monitoring_dashboard_screen.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_header.dart';
import 'package:mytimo/screens/monitoring/widgets/monitored_plant_card.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_no_examination_state.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_bottom_nav_bar.dart';
import 'package:mytimo/screens/monitoring/repositories/plant_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/scan_count_repository_interface.dart';
import 'helpers/phone_surface.dart';

void main() {
  group('Modul 4: Halaman 27_Belum_Ada_Pemeriksaan Review & Widget Tests', () {
    testWidgets('1. Widget pertama kali dibangun tanpa LateInitializationError', (WidgetTester tester) async {
      setPhoneSurface(tester);
      // Pump widget dan segera periksa frame pertama sebelum future selesai
      await tester.pumpWidget(
        const MaterialApp(
          home: MonitoringDashboardScreen(
            plantRepository: MockPlantRepository(initialCount: 2, delay: Duration.zero),
            scanCountRepository: MockScanCountRepository(defaultScanCount: 0, delay: Duration.zero),
          ),
        ),
      );

      // Verifikasi tidak ada exception LateInitializationError saat pertama kali di-build
      expect(tester.takeException(), isNull);

      // Selesaikan async loading
      await tester.pumpAndSettle();
      expect(find.byType(MonitoredPlantCard), findsOneWidget);
    });

    testWidgets('2. Menampilkan seluruh elemen visual sesuai spesifikasi CSS Figma', (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: MonitoringDashboardScreen(
            plantRepository: MockPlantRepository(initialCount: 2, delay: Duration.zero),
            scanCountRepository: MockScanCountRepository(defaultScanCount: 0, delay: Duration.zero),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header
      expect(find.byType(MonitoringHeader), findsOneWidget);
      expect(find.text('Monitoring Tanaman'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

      // Kartu Tanaman yang Dipantau
      expect(find.byType(MonitoredPlantCard), findsOneWidget);
      expect(find.text('TANAMAN YANG DIPANTAU'), findsOneWidget);
      expect(find.text('Tomat Cherry Blok A'), findsOneWidget);
      expect(find.text('Aktif Pantau'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);

      // Empty State Belum Ada Pemeriksaan
      expect(find.byType(MonitoringNoExaminationState), findsOneWidget);
      expect(find.text('Belum ada pemeriksaan'), findsOneWidget);
      expect(
        find.text(
          'Tomat Cherry Blok A belum pernah dipindai. Lakukan pemindaian dan simpan hasil diagnosis untuk mulai memantau perkembangan.',
        ),
        findsOneWidget,
      );
      expect(find.text('Pindai Tanaman'), findsOneWidget);

      // Bottom Nav
      expect(find.byType(MonitoringBottomNavBar), findsOneWidget);
      expect(find.text('Monitor'), findsOneWidget);
    });

    testWidgets('3. Dropdown terbuka di bawah kartu, meredupkan latar, dan memuat kondisi baru',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      // Siapkan mock di mana plant_cherry_a memiliki 0 pemeriksaan dan plant_servo_b memiliki 1 pemeriksaan
      final mockRepo = const MockPlantRepository(initialCount: 2, delay: Duration.zero);
      final mockScanRepo = const MockScanCountRepository(
        defaultScanCount: 0,
        delay: Duration.zero,
        sampleScanCounts: {
          'plant_cherry_a': 0,
          'plant_servo_b': 1,
          'plant_beef_b': 1,
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MonitoringDashboardScreen(
            plantRepository: mockRepo,
            scanCountRepository: mockScanRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pastikan awal berada di Tomat Cherry Blok A (0 pemeriksaan -> Kondisi 2)
      expect(find.text('Tomat Cherry Blok A'), findsOneWidget);
      expect(find.text('Belum ada pemeriksaan'), findsOneWidget);

      // Buka dropdown inline tepat di bawah kartu
      await tester.tap(find.text('Tomat Cherry Blok A'));
      await tester.pumpAndSettle();

      // Verifikasi dropdown menu inline terbuka tepat di bawah kartu
      expect(find.byType(MonitoredPlantDropdownMenu), findsOneWidget);
      expect(find.text('PILIH TANAMAN LAIN'), findsOneWidget);
      expect(find.text('Tomat Servo Bedeng 1'), findsOneWidget);
      expect(find.text('1 pemeriksaan tersimpan'), findsOneWidget);

      // Pilih tanaman kedua: Tomat Servo Bedeng 1
      await tester.tap(find.text('Tomat Servo Bedeng 1'));
      await tester.pumpAndSettle();

      // Verifikasi dropdown tertutup dan kondisi dashboard berpindah ke Kondisi 3 (Baru 1 Pemeriksaan)
      expect(find.byType(MonitoredPlantDropdownMenu), findsNothing);
      expect(find.text('Baru 1 pemeriksaan'), findsOneWidget);
      expect(find.text('RINGKASAN PERKEMBANGAN'), findsOneWidget);
      expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    });

    testWidgets('4. Tombol Pindai Tanaman memanggil callback onNavigateToScan dengan plantId',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      String? scannedPlantId;

      await tester.pumpWidget(
        MaterialApp(
          home: MonitoringDashboardScreen(
            plantRepository: const MockPlantRepository(initialCount: 2, delay: Duration.zero),
            scanCountRepository: const MockScanCountRepository(defaultScanCount: 0, delay: Duration.zero),
            onNavigateToScan: (plantId) {
              scannedPlantId = plantId;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap tombol Pindai Tanaman
      await scrollAndTap(tester, find.text('Pindai Tanaman'));

      // Verifikasi callback eksternal terpanggil dengan plantId yang benar
      expect(scannedPlantId, equals('plant_cherry_a'));
    });

    testWidgets('5. Bebas error overflow pada layar kecil (320x568), Figma (390x844), dan besar (412x915)',
        (WidgetTester tester) async {
      final screenSizes = [
        const Size(320, 568), // iPhone SE / HP entry level
        const Size(390, 844), // Canvas Figma
        const Size(412, 915), // Layar modern Android
      ];

      for (final size in screenSizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          const MaterialApp(
            home: MonitoringDashboardScreen(
              plantRepository: MockPlantRepository(initialCount: 2, delay: Duration.zero),
              scanCountRepository: MockScanCountRepository(defaultScanCount: 0, delay: Duration.zero),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'Tidak boleh ada overflow pada ukuran $size');
      }

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    });
  });
}
