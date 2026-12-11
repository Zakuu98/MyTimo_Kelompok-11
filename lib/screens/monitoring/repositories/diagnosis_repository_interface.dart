import '../models/diagnosis_summary.dart';
import '../models/statistics_models.dart';

/// Kontrak abstraksi (Interface) untuk membaca hasil diagnosis tanaman.
///
/// Modul 4 (Monitoring) hanya membaca (Read-Only) data diagnosis dan pemindaian
/// yang dicatat oleh Anggota 1 dan Anggota 2:
/// - TODO (Anggota 2 - Hasil Diagnosis): Hubungkan ke tabel lokal `diagnoses` untuk mengambil nama penyakit & confidence.
/// - TODO (Anggota 1 - Riwayat Pemindaian): Hubungkan ke tabel lokal `scans` untuk mengambil foto pemeriksaan dan tanggal.
abstract class DiagnosisRepositoryInterface {
  /// Mengambil data diagnosis valid terakhir untuk [plantId] tertentu.
  /// Mengembalikan `null` jika tanaman belum pernah diperiksa/divalidasi.
  Future<DiagnosisSummary?> getLatestDiagnosis(String plantId);

  /// Mengambil daftar riwayat diagnosis valid untuk [plantId], terurut dari terbaru ke terlama.
  /// [limit] menentukan jumlah maksimal riwayat yang diambil (default = 2).
  Future<List<DiagnosisSummary>> getRecentDiagnoses(String plantId, {int limit = 2});

  /// Mengambil seluruh daftar riwayat diagnosis valid untuk [plantId], terurut dari terbaru ke terlama.
  Future<List<DiagnosisSummary>> getDiagnosisHistory(String plantId);

  /// Mengambil seluruh riwayat diagnosis valid dari SEMUA tanaman milik pengguna,
  /// terurut dari yang terbaru ke terlama untuk Halaman 30_Statistik_Diagnosis.
  Future<List<PlantDiagnosisEntry>> getAllDiagnoses();

  /// Mengambil diagnosis valid berdasarkan [scanId], atau `null` bila tidak ditemukan.
  /// TODO (Anggota 2 - Hasil Diagnosis & Anggota 1 - Riwayat Pemindaian): hubungkan ke tabel lokal.
  Future<DiagnosisSummary?> getDiagnosisByScanId(String scanId);
}

/// Implementasi sementara (Mock/Stub) untuk Modul 4.
/// Seluruh data di sini berlabel CONTOH/SAMPLE dan berjalan 100% offline.
class MockDiagnosisRepository implements DiagnosisRepositoryInterface {
  final Map<String, List<DiagnosisSummary>> sampleHistories;
  final Map<String, String> plantNames;
  final Duration delay;

  static const Map<String, String> _defaultPlantNames = {
    'plant_cherry_a': 'Tomat Cherry Blok A',
    'plant_servo_b': 'Tomat Servo Bedeng 1',
    'plant_mawar_c': 'Tomat Mawar Bedeng 4',
    'plant_roma_b': 'Tomat Roma Bedeng 2',
  };

  /// Alias kompatibilitas agar tidak terhitung ganda pada [getAllDiagnoses].
  static const Set<String> _compatibilityAliasIds = {
    'plant_beef_b',
    'plant_roma_c',
  };

  MockDiagnosisRepository({
    Map<String, List<DiagnosisSummary>>? sampleHistories,
    Map<String, String>? plantNames,
    this.delay = const Duration(milliseconds: 100),
  })  : sampleHistories = sampleHistories ?? _buildDefaultSampleHistories(),
        plantNames = plantNames ?? _defaultPlantNames;

  /// Membangun data contoh di dalam kelas dengan tanggal relatif terhadap [DateTime.now]
  /// agar filter periode (7 Hari, 30 Hari, 90 Hari, Semua) & default 30 hari Statistik
  /// memuat >= 4 pemeriksaan dari >= 2 tanaman tersebar di sedikitnya 3 minggu terakhir.
  static Map<String, List<DiagnosisSummary>> _buildDefaultSampleHistories() {
    final now = DateTime.now();

    final cherryAHistories = [
      // Pemeriksaan terbaru: 2 hari yang lalu (minggu ke-4)
      DiagnosisSummary(
        scanId: 'scan_003',
        diseaseName: 'Sehat',
        confidence: 0.98,
        date: now.subtract(const Duration(days: 2)),
        photoPath: null,
        note: 'Fase pemulihan normal tanpa gejala bercak baru.',
      ),
      // Pemeriksaan sebelumnya: 19 hari yang lalu (minggu ke-2 dalam rentang 30 hari)
      DiagnosisSummary(
        scanId: 'scan_001',
        diseaseName: 'Early Blight',
        confidence: 0.94,
        date: now.subtract(const Duration(days: 19)),
        photoPath: null,
        note: 'Bercak cincin menyebar di 3 tangkai daun bawah.',
      ),
    ];

    final servoBHistories = [
      // 1 pemeriksaan: 5 hari yang lalu (masuk filter 7, 30, 90, Semua)
      DiagnosisSummary(
        scanId: 'scan_004',
        diseaseName: 'Bacterial Spot',
        confidence: 0.91,
        date: now.subtract(const Duration(days: 5)),
        photoPath: null,
        note: 'Bintik basah kehitaman di tepi daun.',
      ),
    ];

    // DATA CONTOH/SAMPLE: Roma Bedeng 2 = 3 pemeriksaan (Pemeriksaan pertama, Memburuk, Tetap)
    final romaHistories = [
      // Pemeriksaan 3 (terbaru): 2 hari lalu – Late Blight (Tetap vs sebelumnya)
      DiagnosisSummary(
        scanId: 'scan_roma_003',
        diseaseName: 'Late Blight',
        confidence: 0.90,
        date: now.subtract(const Duration(days: 2)),
        photoPath: null,
        note: 'Bercak minyak meluas ke daun tengah.',
      ),
      // Pemeriksaan 2: 10 hari lalu – Late Blight (Memburuk vs sehat sebelumnya)
      DiagnosisSummary(
        scanId: 'scan_roma_002',
        diseaseName: 'Late Blight',
        confidence: 0.87,
        date: now.subtract(const Duration(days: 10)),
        photoPath: null,
        note: 'Lesi pertama terdeteksi di daun bawah.',
      ),
      // Pemeriksaan 1 (tertua): 40 hari lalu – Sehat (Pemeriksaan pertama)
      DiagnosisSummary(
        scanId: 'scan_roma_001',
        diseaseName: 'Sehat',
        confidence: 0.97,
        date: now.subtract(const Duration(days: 40)),
        photoPath: null,
        note: null,
      ),
    ];

    return {
      // DATA CONTOH/SAMPLE: Cherry A = 2 pemeriksaan (Skenario Membaik: Early Blight -> Sehat)
      'plant_cherry_a': cherryAHistories,

      // DATA CONTOH/SAMPLE: Servo B = 1 pemeriksaan
      'plant_servo_b': servoBHistories,
      'plant_beef_b': servoBHistories, // Alias kompatibilitas

      // DATA CONTOH/SAMPLE: Mawar C = 0 pemeriksaan (Kondisi belum ada pemeriksaan)
      'plant_mawar_c': const [],
      'plant_roma_c': const [], // Alias kompatibilitas

      // DATA CONTOH/SAMPLE: Roma Bedeng 2 = 3 pemeriksaan (Pemeriksaan pertama, Memburuk, Tetap)
      'plant_roma_b': romaHistories,
    };
  }

  @override
  Future<DiagnosisSummary?> getLatestDiagnosis(String plantId) async {
    final recent = await getRecentDiagnoses(plantId, limit: 1);
    if (recent.isNotEmpty) {
      return recent.first;
    }
    return null;
  }

  @override
  Future<List<DiagnosisSummary>> getRecentDiagnoses(String plantId, {int limit = 2}) async {
    final all = await getDiagnosisHistory(plantId);
    return all.take(limit).toList();
  }

  @override
  Future<List<DiagnosisSummary>> getDiagnosisHistory(String plantId) async {
    // Simulasi pembacaan database SQLite/Isar lokal secara asynchronous
    if (delay > Duration.zero) await Future.delayed(delay);

    if (sampleHistories.containsKey(plantId)) {
      return sampleHistories[plantId]!;
    }

    return const [];
  }

  @override
  Future<DiagnosisSummary?> getDiagnosisByScanId(String scanId) async {
    if (delay > Duration.zero) {
      await Future.delayed(
        delay == const Duration(milliseconds: 100)
            ? const Duration(milliseconds: 50)
            : delay,
      );
    }
    for (final list in sampleHistories.values) {
      for (final diag in list) {
        if (diag.scanId == scanId) return diag;
      }
    }
    return null;
  }

  @override
  Future<List<PlantDiagnosisEntry>> getAllDiagnoses() async {
    if (delay > Duration.zero) await Future.delayed(delay);

    final entries = <PlantDiagnosisEntry>[];
    for (final mapEntry in sampleHistories.entries) {
      final plantId = mapEntry.key;
      if (_compatibilityAliasIds.contains(plantId)) {
        continue;
      }

      final resolvedName = plantNames[plantId] ?? plantId;
      for (final diag in mapEntry.value) {
        entries.add(
          PlantDiagnosisEntry(
            plantId: plantId,
            plantName: resolvedName,
            diagnosis: diag,
          ),
        );
      }
    }

    entries.sort((a, b) => b.diagnosis.date.compareTo(a.diagnosis.date));
    return entries;
  }
}

