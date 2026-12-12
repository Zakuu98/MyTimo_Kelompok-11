import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/monitoring/monitoring_dashboard_screen.dart';
import 'screens/monitoring/repositories/diagnosis_repository_interface.dart';
import 'screens/monitoring/repositories/plant_repository_interface.dart';
import 'screens/monitoring/repositories/scan_count_repository_interface.dart';
import 'screens/monitoring/repositories/treatment_repository_interface.dart';
import 'theme/app_colors.dart';

/// Entry point mandiri untuk menjalankan / preview Modul 4 (Monitoring Tanaman)
///
/// Cara menjalankan:
/// flutter run -t lib/main_monitoring.dart
///
/// Tidak memerlukan modifikasi file main.dart bersama.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const MonitoringPreviewApp());
}

class MonitoringPreviewApp extends StatelessWidget {
  const MonitoringPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyTimo - Modul 4 Monitoring Preview',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primaryGreen,
          primary: AppColors.primaryGreen,
        ),
      ),
      // Bungkus aplikasi preview dengan lebar maksimum 390 di web/desktop agar tampil seperti HP
      builder: (context, child) {
        return ColoredBox(
          color: const Color(0xFF1E1E1E), // Latar gelap frame browser/desktop
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390.0),
              child: ClipRect(
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        );
      },
      // Default: Mock tanaman untuk pengujian semua kondisi dashboard
      // - Tomat Cherry Blok A: 2 pemeriksaan -> Kondisi 4 (27_Monitoring_Tanaman, tren Membaik)
      // - Tomat Servo Bedeng 1: 1 pemeriksaan -> Kondisi 3 (27_Baru_1_Pemeriksaan, tren Tetap)
      // - Tomat Mawar Bedeng 4: 0 pemeriksaan -> Kondisi 2 (27_Belum_Ada_Pemeriksaan)
      // - Tomat Roma Bedeng 2: 3 pemeriksaan -> Kondisi 4 (Timeline: Pemeriksaan pertama, Memburuk, Tetap)
      home: MonitoringDashboardScreen(
        showDebugControls: true, // DEBUG ONLY: Mengaktifkan tombol uji coba navigasi kondisi di preview
        plantRepository: const MockPlantRepository(initialCount: 4),
        scanCountRepository: const MockScanCountRepository(
          defaultScanCount: 2,
          sampleScanCounts: {
            'plant_cherry_a': 2, // DATA CONTOH/SAMPLE: 2 pemeriksaan (Kondisi 4 - Membaik)
            'plant_servo_b': 1, // DATA CONTOH/SAMPLE: 1 pemeriksaan (Kondisi 3 - Tetap)
            'plant_mawar_c': 0, // DATA CONTOH/SAMPLE: 0 pemeriksaan (Kondisi 2)
            'plant_roma_b': 3, // DATA CONTOH/SAMPLE: 3 pemeriksaan (Kondisi 4 - Memburuk, Tetap)
            // Alias kompatibilitas
            'plant_beef_b': 1,
            'plant_roma_c': 0,
          },
        ),
        diagnosisRepository: MockDiagnosisRepository(),
        treatmentRepository: const MockTreatmentRepository(
          sampleTreatments: {
            'plant_cherry_a': 'Pemupukan NPK Seimbang & Pemangkasan Daun Bawah', // DATA CONTOH/SAMPLE
            'plant_servo_b': 'Semprot Bakterisida Tembaga Oksiklorida 2g/L (Hari ke-2)', // DATA CONTOH/SAMPLE
            'plant_roma_b': 'Semprot Fungisida Mankozeb 2g/L setiap 7 hari', // DATA CONTOH/SAMPLE
            'plant_beef_b': 'Semprot Bakterisida Tembaga Oksiklorida 2g/L (Hari ke-2)',
            'plant_mawar_c': null,
            'plant_roma_c': null,
          },
        ),
      ),
      routes: {
        '/home': (context) => Scaffold(
              appBar: AppBar(title: const Text('Beranda')),
              body: const Center(child: Text('Simulasi Route Beranda')),
            ),
      },
    );
  }
}
