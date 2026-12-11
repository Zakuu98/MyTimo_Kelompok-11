/// Kontrak abstraksi (Interface) untuk membaca ringkasan tindakan penanganan (treatment) aktif.
///
/// Modul 4 (Monitoring) hanya membaca (Read-Only) data penanganan yang dicatat oleh Anggota 3:
/// - TODO (Anggota 3 - Rekomendasi & Penanganan): Hubungkan ke tabel lokal `plant_treatments`
///   atau status jadwal penanganan aktif tanaman.
abstract class TreatmentRepositoryInterface {
  /// Mengambil teks ringkasan penanganan aktif untuk [plantId].
  /// Mengembalikan `null` jika tidak ada penanganan aktif yang sedang berjalan.
  Future<String?> getActiveTreatmentSummary(String plantId);

  /// Mengambil teks ringkasan treatment/rencana tindakan untuk hasil pemeriksaan [scanId] tertentu.
  /// Mengembalikan `null` jika tidak ada catatan treatment pada pemeriksaan ini.
  /// TODO (Anggota 3 - Rekomendasi & Penanganan): Hubungkan ke tabel riwayat tindakan per scan.
  Future<String?> getTreatmentSummaryForScan(String scanId);
}

/// Implementasi sementara (Mock/Stub) untuk Modul 4.
/// Seluruh data di sini berlabel CONTOH/SAMPLE dan berjalan 100% offline.
class MockTreatmentRepository implements TreatmentRepositoryInterface {
  final Map<String, String?> sampleTreatments;
  final Map<String, String?> sampleScanTreatments;
  final Duration delay;

  const MockTreatmentRepository({
    this.delay = const Duration(milliseconds: 100),
    this.sampleTreatments = const {
      // DATA CONTOH/SAMPLE: Sesuai teks Figma "Treatment aktif: Semprot..."
      'plant_cherry_a': 'Pemupukan NPK Seimbang & Pemangkasan Daun Bawah',
      'plant_servo_b': 'Semprot Bakterisida Tembaga Oksiklorida 2g/L (Hari ke-2)',
      'plant_beef_b': 'Semprot Bakterisida Tembaga Oksiklorida 2g/L (Hari ke-2)',
      'plant_mawar_c': null, // Tanaman C tanpa treatment aktif untuk menguji kondisional null
      'plant_roma_c': null,
      'plant_roma_b': 'Semprot Fungisida Mankozeb 2g/L setiap 7 hari', // DATA CONTOH/SAMPLE
    },
    this.sampleScanTreatments = const {
      // DATA CONTOH/SAMPLE: Ringkasan tindakan per pemeriksaan scan
      'scan_003': 'Treatment: Pemangkasan & Pemupukan NPK',
      'scan_001': 'Treatment: Semprot Fungisida Mankozeb 2g/L',
      'scan_004': 'Treatment: Semprot Bakterisida Tembaga Oksiklorida 2g/L',
      // DATA CONTOH/SAMPLE: Roma Bedeng 2 – 3 pemeriksaan
      'scan_roma_003': 'Treatment: Semprot Mankozeb 2g/L setiap 7 hari (Hari ke-2)',
      'scan_roma_002': 'Treatment: Isolasi tanaman & Semprot Mankozeb perdana',
      'scan_roma_001': null, // Tidak ada treatment karena sehat
    },
  });

  @override
  Future<String?> getActiveTreatmentSummary(String plantId) async {
    // Simulasi pembacaan database SQLite lokal secara asynchronous
    if (delay > Duration.zero) await Future.delayed(delay);

    // DATA CONTOH/SAMPLE: Ambil ringkasan treatment berdasarkan ID tanaman
    if (sampleTreatments.containsKey(plantId)) {
      return sampleTreatments[plantId];
    }

    return null;
  }

  @override
  Future<String?> getTreatmentSummaryForScan(String scanId) async {
    if (delay > Duration.zero) {
      await Future.delayed(
        delay == const Duration(milliseconds: 100)
            ? const Duration(milliseconds: 50)
            : delay,
      );
    }

    if (sampleScanTreatments.containsKey(scanId)) {
      return sampleScanTreatments[scanId];
    }

    return null;
  }
}
