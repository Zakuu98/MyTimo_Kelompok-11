import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/monitoring/monitoring_dashboard_screen.dart';
import 'screens/monitoring/repositories/diagnosis_repository_interface.dart';
import 'screens/monitoring/repositories/plant_repository_interface.dart';
import 'screens/monitoring/repositories/scan_count_repository_interface.dart';
import 'screens/monitoring/repositories/treatment_repository_interface.dart';
import 'theme/app_colors.dart';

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
      builder: (context, child) {
        return ColoredBox(
          color: const Color(0xFF1E1E1E),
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
      home: MonitoringDashboardScreen(
        showDebugControls: true,
        plantRepository: const MockPlantRepository(initialCount: 4),
        scanCountRepository: const MockScanCountRepository(
          defaultScanCount: 2,
          sampleScanCounts: {
            'plant_cherry_a': 2,
            'plant_servo_b': 1,
            'plant_mawar_c': 0,
            'plant_roma_b': 3,
            'plant_beef_b': 1,
            'plant_roma_c': 0,
          },
        ),
        diagnosisRepository: MockDiagnosisRepository(),
        treatmentRepository: const MockTreatmentRepository(
          sampleTreatments: {
            'plant_cherry_a': 'Pemupukan NPK Seimbang & Pemangkasan Daun Bawah',
            'plant_servo_b': 'Semprot Bakterisida Tembaga Oksiklorida 2g/L (Hari ke-2)',
            'plant_roma_b': 'Semprot Fungisida Mankozeb 2g/L setiap 7 hari',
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
