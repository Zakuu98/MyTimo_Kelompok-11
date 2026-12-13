import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:mytimo/providers/navigation_provider.dart';
import 'package:mytimo/providers/plant_provider.dart';
import 'package:mytimo/screens/scan/photo_preview_screen.dart';

void main() {
  Widget buildTestablePhotoPreviewScreen({
    String? imagePath,
    String? plantName,
    String? leafConditionNotes,
    Size screenSize = const Size(390, 844),
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => PlantProvider()),
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: screenSize,
          padding: const EdgeInsets.only(top: 44, bottom: 34),
        ),
        child: MaterialApp(
          home: PhotoPreviewScreen(
            imagePath: imagePath,
            plantName: plantName,
            leafConditionNotes: leafConditionNotes,
          ),
        ),
      ),
    );
  }

  group('PhotoPreviewScreen Figma Pratinjau_Foto Tests', () {
    testWidgets('Renders all Figma Pratinjau_Foto UI elements on 390x844',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestablePhotoPreviewScreen());
      await tester.pump();

      expect(find.text('Pratinjau Foto Daun'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      expect(find.byType(Image), findsWidgets);

      expect(find.text('Kualitas Citra Memenuhi Syarat'), findsOneWidget);
      expect(
        find.text('Resolusi 1080×1080 • Format JPEG • Fokus Daun Baik'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      expect(find.text('Hubungkan ke Tanaman *'), findsOneWidget);
      expect(find.text('Tomat Cherry Blok A'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);

      expect(find.text('Catatan Kondisi Daun'), findsOneWidget);
      expect(
        find.text('Bercak cincin kecokelatan di daun bawah ke-3'),
        findsOneWidget,
      );

      expect(find.text('Foto Ulang'), findsOneWidget);
      expect(find.text('Lanjut Diagnosis AI'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Tanaman'), findsOneWidget);
      expect(find.text('Pindai'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Monitor'), findsOneWidget);
    });

    testWidgets(
        'Renders cleanly without overflow on compact 360x640 mobile screen',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestablePhotoPreviewScreen(
        screenSize: const Size(360, 640),
      ));
      await tester.pump();

      expect(find.text('Pratinjau Foto Daun'), findsOneWidget);
      expect(find.text('Kualitas Citra Memenuhi Syarat'), findsOneWidget);
      expect(find.text('Hubungkan ke Tanaman *'), findsOneWidget);
      expect(find.text('Catatan Kondisi Daun'), findsOneWidget);
      expect(find.text('Foto Ulang'), findsOneWidget);
      expect(find.text('Lanjut Diagnosis AI'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tapping Foto Ulang pops screen', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => NavigationProvider()),
            ChangeNotifierProvider(create: (_) => PlantProvider()),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    ctx,
                    MaterialPageRoute(
                      builder: (_) => const PhotoPreviewScreen(),
                    ),
                  );
                },
                child: const Text('Open Preview'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Open Preview'));
      await tester.pumpAndSettle();

      expect(find.text('Pratinjau Foto Daun'), findsOneWidget);

      await tester.tap(find.text('Foto Ulang'));
      await tester.pumpAndSettle();

      expect(find.text('Pratinjau Foto Daun'), findsNothing);
      expect(find.text('Open Preview'), findsOneWidget);
    });

    testWidgets(
        'Tapping Hubungkan ke Tanaman opens modal and selecting plant updates name',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestablePhotoPreviewScreen());
      await tester.pump();

      expect(find.text('Tomat Cherry Blok A'), findsOneWidget);

      await tester.tap(find.text('Tomat Cherry Blok A'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Tanaman Terhubung'), findsOneWidget);

      expect(find.text('Tomat Servo Bedeng 1'), findsOneWidget);
      await tester.tap(find.text('Tomat Servo Bedeng 1'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Tanaman Terhubung'), findsNothing);
      expect(find.text('Tomat Servo Bedeng 1'), findsOneWidget);
    });

    testWidgets('Editing Catatan Kondisi Daun updates text field',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestablePhotoPreviewScreen());
      await tester.pump();

      final notesFinder = find.byType(TextField);
      expect(notesFinder, findsOneWidget);

      await tester.enterText(
          notesFinder, 'Daun mulai menguning di bagian tepi bawah');
      await tester.pump();

      expect(
        find.text('Daun mulai menguning di bagian tepi bawah'),
        findsOneWidget,
      );
    });

    testWidgets(
        'Tapping Lanjut Diagnosis AI processes and displays Diagnosis Result modal',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestablePhotoPreviewScreen(
        plantName: 'Tomat Cherry Blok A',
      ));
      await tester.pump();

      await tester.tap(find.text('Lanjut Diagnosis AI'));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Hasil Diagnosis Tomat Cherry Blok A'), findsOneWidget);
      expect(find.text('Penyakit Terdeteksi: Early Blight'), findsOneWidget);
      expect(find.text('Simpan Hasil'), findsOneWidget);
      expect(find.text('Tutup'), findsOneWidget);

      await tester.tap(find.text('Tutup'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Penyakit Terdeteksi: Early Blight'), findsNothing);
    });

    testWidgets(
        'Exit confirmation dialog on unfinished scan shows 3 actions and works properly',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => NavigationProvider()),
            ChangeNotifierProvider(create: (_) => PlantProvider()),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        ctx,
                        MaterialPageRoute(
                          builder: (_) => const PhotoPreviewScreen(
                            imagePath: 'assets/images/hero_tomatoes.webp',
                            plantName: 'Tomat Cherry Blok A',
                          ),
                        ),
                      );
                    },
                    child: const Text('Buka Pratinjau'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Pratinjau'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Pemindaian Belum Selesai'), findsOneWidget);
      expect(find.text('Ingatkan Saya'), findsOneWidget);
      expect(find.text('Lanjutkan Pemindaian'), findsOneWidget);
      expect(find.text('Keluar Tanpa Pengingat'), findsOneWidget);

      await tester.tap(find.text('Ingatkan Saya'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih Tanggal & Waktu Pengingat:'), findsOneWidget);
      expect(find.text('Pilih Tanggal & Waktu'), findsOneWidget);

      await tester.tap(find.text('Lanjutkan Pemindaian'));
      await tester.pumpAndSettle();
      expect(find.text('Pemindaian Belum Selesai'), findsNothing);
      expect(find.text('Pratinjau Foto Daun'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar Tanpa Pengingat'));
      await tester.pumpAndSettle();

      expect(find.text('Pratinjau Foto Daun'), findsNothing);
      expect(find.text('Buka Pratinjau'), findsOneWidget);
    });
  });
}
