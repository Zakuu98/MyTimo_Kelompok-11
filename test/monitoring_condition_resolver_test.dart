import 'package:flutter_test/flutter_test.dart';
import 'package:mytimo/screens/monitoring/models/monitoring_dashboard_condition.dart';

void main() {
  group('resolveDashboardCondition Unit Test (Modul 4 - Monitoring Tanaman)', () {
    test('1. Mengembalikan noPlant jika jumlah tanaman <= 0', () {
      // Kondisi tanaman kosong
      expect(
        resolveDashboardCondition(0, 0),
        equals(MonitoringDashboardCondition.noPlant),
      );
      expect(
        resolveDashboardCondition(0, 1),
        equals(MonitoringDashboardCondition.noPlant),
      );
      expect(
        resolveDashboardCondition(0, 5),
        equals(MonitoringDashboardCondition.noPlant),
      );
      // Nilai negatif tanaman
      expect(
        resolveDashboardCondition(-1, 0),
        equals(MonitoringDashboardCondition.noPlant),
      );
    });

    test('2. Mengembalikan hasPlantsNoDiagnosis jika ada tanaman tetapi pemeriksaan = 0', () {
      // Ada tanaman tapi belum pernah dipindai
      expect(
        resolveDashboardCondition(1, 0),
        equals(MonitoringDashboardCondition.hasPlantsNoDiagnosis),
      );
      expect(
        resolveDashboardCondition(3, 0),
        equals(MonitoringDashboardCondition.hasPlantsNoDiagnosis),
      );
      // Nilai negatif pemeriksaan
      expect(
        resolveDashboardCondition(2, -1),
        equals(MonitoringDashboardCondition.hasPlantsNoDiagnosis),
      );
    });

    test('3. Mengembalikan singleDiagnosis jika tanaman memiliki TEPAT 1 pemeriksaan', () {
      // Frame 27_Baru_1_Pemeriksaan
      expect(
        resolveDashboardCondition(1, 1),
        equals(MonitoringDashboardCondition.singleDiagnosis),
      );
      expect(
        resolveDashboardCondition(4, 1),
        equals(MonitoringDashboardCondition.singleDiagnosis),
      );
    });

    test('4. Mengembalikan multipleDiagnosis jika tanaman memiliki >= 2 pemeriksaan', () {
      // Tepat 2 pemeriksaan
      expect(
        resolveDashboardCondition(1, 2),
        equals(MonitoringDashboardCondition.multipleDiagnosis),
      );
      // Lebih dari 2 pemeriksaan (misal 5 atau 10 pemeriksaan)
      expect(
        resolveDashboardCondition(2, 5),
        equals(MonitoringDashboardCondition.multipleDiagnosis),
      );
      expect(
        resolveDashboardCondition(3, 10),
        equals(MonitoringDashboardCondition.multipleDiagnosis),
      );
    });
  });
}
