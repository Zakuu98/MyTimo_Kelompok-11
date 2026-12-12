/// Representasi kondisi data pada Dashboard Monitoring Tanaman (Modul 4)
///
/// Modul Monitoring bergantung pada data dari modul-modul sebelumnya:
/// Anggota 1 (Tanaman) -> Anggota 1 (Pindai) -> Anggota 2 (Diagnosis) -> Anggota 3 (Penanganan) -> Anggota 4 (Monitoring).
///
/// Karena itu, Dashboard memiliki 4 kemungkinan kondisi tampilan:
/// 1. [noPlant]: Belum ada tanaman terdaftar di database (Halaman 27_Belum_Ada_Tanaman).
/// 2. [hasPlantsNoDiagnosis]: Sudah ada tanaman, tetapi belum pernah dilakukan pemindaian/diagnosis (Halaman 27_Belum_Ada_Pemeriksaan).
/// 3. [singleDiagnosis]: Baru ada 1 riwayat pemeriksaan (Halaman 27_Baru_1_Pemeriksaan, fitur perbandingan dikunci).
/// 4. [multipleDiagnosis]: Sudah ada 2 pemeriksaan atau lebih (Semua fitur: timeline, perbandingan, statistik, rekap aktif).
enum MonitoringDashboardCondition {
  /// Kondisi 1: Database tanaman masih kosong (jumlah tanaman = 0)
  noPlant,

  /// Kondisi 2: Sudah ada tanaman, tetapi belum ada hasil diagnosis (jumlah pemeriksaan = 0)
  hasPlantsNoDiagnosis,

  /// Kondisi 3: Baru memiliki 1 data diagnosis valid (fitur perbandingan dikunci)
  singleDiagnosis,

  /// Kondisi 4: Memiliki minimal 2 data diagnosis valid (semua fitur aktif)
  multipleDiagnosis,
}

/// Fungsi murni (pure function) untuk menentukan kondisi tampilan Dashboard Monitoring.
///
/// Aturan pemetaan:
/// - [plantCount] <= 0 -> [MonitoringDashboardCondition.noPlant]
/// - [examinationCount] <= 0 -> [MonitoringDashboardCondition.hasPlantsNoDiagnosis]
/// - [examinationCount] == 1 -> [MonitoringDashboardCondition.singleDiagnosis]
/// - [examinationCount] >= 2 -> [MonitoringDashboardCondition.multipleDiagnosis]
///
/// Catatan Asumsi Teknis:
/// [examinationCount] yang dihitung HANYA pemeriksaan yang memiliki hasil diagnosis
/// dengan status validasi valid (bukan draf atau pemindaian gagal/blur).
MonitoringDashboardCondition resolveDashboardCondition(
  int plantCount,
  int examinationCount,
) {
  if (plantCount <= 0) {
    return MonitoringDashboardCondition.noPlant;
  }
  if (examinationCount <= 0) {
    return MonitoringDashboardCondition.hasPlantsNoDiagnosis;
  }
  if (examinationCount == 1) {
    return MonitoringDashboardCondition.singleDiagnosis;
  }
  return MonitoringDashboardCondition.multipleDiagnosis;
}
