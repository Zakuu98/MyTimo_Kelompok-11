/// Kontrak abstraksi (Interface) untuk membaca jumlah riwayat pemeriksaan/pemindaian.
///
/// Modul 4 (Monitoring) hanya membaca (Read-Only) data pemindaian dan diagnosis
/// yang dicatat oleh Anggota 1 dan Anggota 2:
/// - TODO (Anggota 1 - Riwayat Pemindaian): Hubungkan ke tabel lokal `scan_history`.
/// - TODO (Anggota 2 - Hasil Diagnosis): Hubungkan ke tabel lokal `diagnoses` untuk validasi status.
abstract class ScanCountRepositoryInterface {
  /// Mengambil jumlah pemindaian/diagnosis tersimpan untuk [plantId] tertentu.
  /// - 0 pemeriksaan  -> Kondisi 2: [hasPlantsNoDiagnosis] (27_Belum_Ada_Pemeriksaan)
  /// - 1 pemeriksaan  -> Kondisi 3: [singleDiagnosis]
  /// - >= 2 pemeriksaan -> Kondisi 4: [multipleDiagnosis]
  Future<int> getScanCount(String plantId);
}

/// Implementasi sementara (Mock/Stub) untuk Modul 4.
/// Seluruh data di sini berlabel CONTOH/SAMPLE dan berjalan offline.
class MockScanCountRepository implements ScanCountRepositoryInterface {
  final int defaultScanCount;
  final Map<String, int>? sampleScanCounts;
  final Duration delay;

  const MockScanCountRepository({
    this.defaultScanCount = 0,
    this.sampleScanCounts,
    this.delay = const Duration(milliseconds: 100),
  });

  @override
  Future<int> getScanCount(String plantId) async {
    // Simulasi pembacaan database SQLite/Isar lokal secara asynchronous
    if (delay > Duration.zero) await Future.delayed(delay);

    // DATA CONTOH/SAMPLE: Pengecekan data simulasi per ID tanaman
    if (sampleScanCounts != null && sampleScanCounts!.containsKey(plantId)) {
      return sampleScanCounts![plantId]!;
    }

    return defaultScanCount;
  }
}
