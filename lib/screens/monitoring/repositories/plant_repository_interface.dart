import '../models/plant_summary.dart';

/// Kontrak abstraksi (Interface) untuk membaca data Tanaman milik Anggota 1.
///
/// ATURAN KETAT MODUL 4:
/// - Hanya membaca (Read-Only), TIDAK BOLEH menulis atau mengubah data tanaman.
/// - Implementasi nyata akan mengambil data dari database lokal (SQLite/Isar)
///   yang dibuat oleh Anggota 1.
abstract class PlantRepositoryInterface {
  /// Mengambil jumlah total tanaman yang dimiliki petani.
  Future<int> getPlantCount();

  /// Mengambil daftar ringkas tanaman untuk pilihan filter/monitoring.
  Future<List<PlantSummary>> getPlantSummaries();
}

/// Implementasi sementara (Mock/Stub) untuk Modul 4 saat modul Anggota 1 belum terhubung.
/// Semua data di sini berlabel CONTOH/SAMPLE dan berjalan 100% offline.
///
/// TODO (Anggota 1 - Pengelolaan Tanaman):
/// Ganti instansiasi kelas ini dengan `LocalDatabasePlantRepository` ketika tabel SQLite
/// `plants` milik Anggota 1 sudah selesai dibuat.
class MockPlantRepository implements PlantRepositoryInterface {
  final int initialCount;
  final Duration delay;

  const MockPlantRepository({
    this.initialCount = 0,
    this.delay = const Duration(milliseconds: 100),
  });

  @override
  Future<int> getPlantCount() async {
    if (delay > Duration.zero) await Future.delayed(delay);
    return initialCount;
  }

  @override
  Future<List<PlantSummary>> getPlantSummaries() async {
    if (delay > Duration.zero) await Future.delayed(delay);
    if (initialCount == 0) return [];

    // DATA CONTOH/SAMPLE: Daftar tanaman contoh milik petani tomat
    // Foto tanaman opsional: jika photoPath null, sistem menampilkan placeholder default.
    final now = DateTime.now();
    final samplePlants = [
      PlantSummary(
        id: 'plant_cherry_a',
        name: 'Tomat Cherry Blok A', // DATA CONTOH/SAMPLE
        imagePath: 'assets/images/hero_tomatoes.webp',
        isActive: true,
        scanCount: 0,
        plantedDate: now.subtract(const Duration(days: 63)), // DATA CONTOH/SAMPLE: Umur 63 HST
      ),
      PlantSummary(
        id: 'plant_servo_b',
        name: 'Tomat Servo Bedeng 1', // DATA CONTOH/SAMPLE
        imagePath: 'assets/images/hero_tomatoes.webp',
        isActive: true,
        scanCount: 1, // Memiliki 1 pemeriksaan untuk uji coba dropdown
        plantedDate: now.subtract(const Duration(days: 45)), // DATA CONTOH/SAMPLE: Umur 45 HST
      ),
      PlantSummary(
        id: 'plant_mawar_c',
        name: 'Tomat Mawar Bedeng 4', // DATA CONTOH/SAMPLE
        imagePath: null, // Simulasi tanaman tanpa foto (placeholder)
        isActive: false,
        scanCount: 3,
        plantedDate: now.subtract(const Duration(days: 14)), // DATA CONTOH/SAMPLE: Umur 14 HST
      ),
      PlantSummary(
        id: 'plant_roma_b',
        name: 'Tomat Roma Bedeng 2', // DATA CONTOH/SAMPLE
        imagePath: 'assets/images/hero_tomatoes.webp',
        isActive: true,
        scanCount: 3, // DATA CONTOH/SAMPLE: 3 pemeriksaan (Pemeriksaan pertama, Memburuk, Tetap)
        plantedDate: now.subtract(const Duration(days: 55)), // DATA CONTOH/SAMPLE: Umur 55 HST
      ),
    ];

    if (initialCount <= samplePlants.length) {
      return samplePlants.sublist(0, initialCount);
    }

    return List.generate(
      initialCount,
      (index) => PlantSummary(
        id: 'plant_${index + 1}',
        name: index == 0 ? 'Tomat Cherry Blok A' : 'Tomat Varietas ${index + 1}', // DATA CONTOH/SAMPLE
        imagePath: 'assets/images/hero_tomatoes.webp',
        isActive: true,
        scanCount: 0,
      ),
    );
  }
}
