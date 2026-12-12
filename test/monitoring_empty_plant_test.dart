import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mytimo/screens/monitoring/monitoring_dashboard_screen.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_header.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_empty_state.dart';
import 'package:mytimo/screens/monitoring/widgets/plant_pot_empty_illustration.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_bottom_nav_bar.dart';
import 'package:mytimo/screens/monitoring/repositories/plant_repository_interface.dart';
import 'helpers/phone_surface.dart';

void main() {
  group('Modul 4: Halaman 27_Belum_Ada_Tanaman Widget Tests', () {
    testWidgets('Menampilkan seluruh elemen visual sesuai spesifikasi Figma', (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: MonitoringDashboardScreen(
            plantRepository: MockPlantRepository(initialCount: 0, delay: Duration.zero),
          ),
        ),
      );

      // Tunggu asynchronous fetch dari repository selesai
      await tester.pumpAndSettle();

      // 1. Verifikasi Header
      expect(find.byType(MonitoringHeader), findsOneWidget);
      expect(find.text('Monitoring Tanaman'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

      // 2. Verifikasi Konten Kosong (Empty State)
      expect(find.byType(MonitoringEmptyState), findsOneWidget);
      expect(find.byType(PlantPotEmptyIllustration), findsOneWidget);
      expect(find.text('Belum Ada Data Tanaman'), findsOneWidget);
      // Verifikasi auto-wrap text (tanpa '\n' manual)
      expect(
        find.text('Tambahkan tanaman tomat pertama Anda untuk memulai pemantauan kesehatan dan riwayat pemindaian.'),
        findsOneWidget,
      );
      expect(find.text('+ Tambah Tanaman Baru'), findsOneWidget);

      // 3. Verifikasi Bottom Navigation Bar
      expect(find.byType(MonitoringBottomNavBar), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Tanaman'), findsOneWidget);
      expect(find.text('Pindai'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Monitor'), findsOneWidget);
    });

    testWidgets('Interaktivitas tombol lonceng dan tombol tambah tanaman', (WidgetTester tester) async {
      setPhoneSurface(tester);
      bool addPlantClicked = false;
      bool notificationClicked = false;

      await tester.pumpWidget(
        MaterialApp(
          home: MonitoringDashboardScreen(
            plantRepository: const MockPlantRepository(initialCount: 0, delay: Duration.zero),
            onNavigateToAddPlant: () {
              addPlantClicked = true;
            },
            onNavigateToNotifications: () {
              notificationClicked = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Test tombol lonceng notifikasi
      await tester.tap(find.byIcon(Icons.notifications_none_rounded));
      await tester.pumpAndSettle();
      expect(notificationClicked, isTrue);

      // Test tombol "+ Tambah Tanaman Baru"
      await scrollAndTap(tester, find.text('+ Tambah Tanaman Baru'));
      expect(addPlantClicked, isTrue);
    });

    testWidgets('Uji responsivitas bebas overflow pada berbagai resolusi layar', (WidgetTester tester) async {
      // Daftar ukuran layar: HP kecil (320x568), Layar Figma (390x844), Layar Besar (412x915)
      final screenSizes = [
        const Size(320, 568), // iPhone SE / HP entry level
        const Size(390, 844), // Ukuran Kanvas Figma
        const Size(412, 915), // Layar standar Android modern
      ];

      for (final size in screenSizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          const MaterialApp(
            home: MonitoringDashboardScreen(
              plantRepository: MockPlantRepository(initialCount: 0, delay: Duration.zero),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Pastikan tidak ada exception overflow yang dilempar oleh framework Flutter
        expect(tester.takeException(), isNull, reason: 'Tidak boleh ada overflow pada ukuran $size');
      }

      // Reset view size
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    });
  });
}
