import '../models/monitoring_record_models.dart';

/// Kontrak abstraksi CRUD lokal untuk catatan [MonitoringRecord] milik Modul 4 (Anggota 4).
///
/// TODO (Anggota 4 - Persistensi Lokal):
/// Ganti implementasi sementara [InMemoryMonitoringRecordRepository] dengan repository
/// database lokal (mis. SQLite/Isar) setelah skema tabel `monitoring_records` dan pilihan
/// database lokal disepakati seluruh tim.
abstract class MonitoringRecordRepositoryInterface {
  /// Mengambil daftar record monitoring untuk [plantId], terurut terbaru di atas.
  Future<List<MonitoringRecord>> getRecords(String plantId);

  /// Mengambil satu record berdasarkan [id], atau `null` bila tidak ditemukan.
  Future<MonitoringRecord?> getRecord(String id);

  /// Menyimpan record monitoring baru dan mengembalikannya.
  Future<MonitoringRecord> createRecord(MonitoringRecord record);

  /// Memperbarui record monitoring yang sudah ada dan mengembalikannya.
  Future<MonitoringRecord> updateRecord(MonitoringRecord record);

  /// Menghapus record monitoring berdasarkan [id]. Tidak melempar error bila [id] tidak ditemukan.
  Future<void> deleteRecord(String id);
}

/// Implementasi SEMENTARA di memori untuk Modul 4 (DATA CONTOH/SAMPLE).
///
/// Catatan penting:
/// - Data hanya hidup di memori dan akan hilang saat aplikasi ditutup.
/// - Satu instance bersama ([InMemoryMonitoringRecordRepository.shared]) dipakai di seluruh
///   modul agar halaman Rekap, Form Tambah/Edit, dan Detail membaca sumber data yang sama.
class InMemoryMonitoringRecordRepository
    implements MonitoringRecordRepositoryInterface {
  /// Instance bersama seluruh modul agar perubahan CRUD langsung tersinkronisasi antar layar.
  static final InMemoryMonitoringRecordRepository shared =
      InMemoryMonitoringRecordRepository();

  final List<MonitoringRecord> _records;
  final Duration delay;
  int _idSeed = 0;

  InMemoryMonitoringRecordRepository({
    List<MonitoringRecord>? initialRecords,
    this.delay = const Duration(milliseconds: 80),
  }) : _records = List<MonitoringRecord>.from(
          initialRecords ?? _buildDefaultSampleRecords(),
        );

  String _generateRecordId() =>
      'rec_${DateTime.now().microsecondsSinceEpoch}_${++_idSeed}';

  static List<MonitoringRecord> _buildDefaultSampleRecords() {
    final now = DateTime.now();

    return [
      // DATA CONTOH/SAMPLE: Cherry A -> 3 record (Membaik, Tetap, Memburuk)
      MonitoringRecord(
        id: 'rec_cherry_003',
        plantId: 'plant_cherry_a',
        date: now.subtract(const Duration(days: 1)),
        note: 'Daun baru muncul segar tanpa lesi.',
        status: RecordStatus.improved,
        linkedScanId: 'scan_003',
        conditionLabel: 'Sehat',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      MonitoringRecord(
        id: 'rec_cherry_002',
        plantId: 'plant_cherry_a',
        date: now.subtract(const Duration(days: 10)),
        note: 'Bercak pada tangkai bawah mulai mengering dan tidak meluas.',
        status: RecordStatus.same,
        linkedScanId: null,
        conditionLabel: null,
        createdAt: now.subtract(const Duration(days: 10)),
      ),
      MonitoringRecord(
        id: 'rec_cherry_001',
        plantId: 'plant_cherry_a',
        date: now.subtract(const Duration(days: 18)),
        note: 'Bercak cincin aktif mulai meluas di tiga tangkai bawah.',
        status: RecordStatus.worsened,
        linkedScanId: 'scan_001',
        conditionLabel: 'Early Blight',
        createdAt: now.subtract(const Duration(days: 18)),
      ),

      // DATA CONTOH/SAMPLE: Roma Bedeng 2 -> 2 record
      MonitoringRecord(
        id: 'rec_roma_002',
        plantId: 'plant_roma_b',
        date: now.subtract(const Duration(days: 2)),
        note: 'Lesi di daun tengah belum berkurang setelah penyemprotan kedua.',
        status: RecordStatus.same,
        linkedScanId: 'scan_roma_003',
        conditionLabel: 'Late Blight',
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      MonitoringRecord(
        id: 'rec_roma_001',
        plantId: 'plant_roma_b',
        date: now.subtract(const Duration(days: 9)),
        note: 'Muncul bercak minyak pada tepi daun bagian bawah.',
        status: RecordStatus.worsened,
        linkedScanId: 'scan_roma_002',
        conditionLabel: 'Late Blight',
        createdAt: now.subtract(const Duration(days: 9)),
      ),
      // Servo Bedeng 1 (plant_servo_b) & Mawar Bedeng 4 (plant_mawar_c): 0 record untuk uji state kosong
    ];
  }

  @override
  Future<List<MonitoringRecord>> getRecords(String plantId) async {
    if (delay > Duration.zero) await Future.delayed(delay);
    final plantRecords =
        _records.where((record) => record.plantId == plantId).toList();
    return List.unmodifiable(sortRecordsNewestFirst(plantRecords));
  }

  @override
  Future<MonitoringRecord?> getRecord(String id) async {
    if (delay > Duration.zero) {
      await Future.delayed(
        delay == const Duration(milliseconds: 80)
            ? const Duration(milliseconds: 50)
            : delay,
      );
    }
    for (final record in _records) {
      if (record.id == id) return record;
    }
    return null;
  }

  @override
  Future<MonitoringRecord> createRecord(MonitoringRecord record) async {
    if (delay > Duration.zero) await Future.delayed(delay);
    final toSave = record.id.trim().isEmpty
        ? record.copyWith(id: _generateRecordId())
        : record;
    _records.removeWhere((existing) => existing.id == toSave.id);
    _records.add(toSave);
    return toSave;
  }

  @override
  Future<MonitoringRecord> updateRecord(MonitoringRecord record) async {
    if (delay > Duration.zero) await Future.delayed(delay);
    final index = _records.indexWhere((existing) => existing.id == record.id);
    if (index >= 0) {
      final existing = _records[index];
      final preserved = record.copyWith(
        id: existing.id,
        plantId: existing.plantId,
        createdAt: existing.createdAt,
      );
      _records[index] = preserved;
      return preserved;
    }
    _records.add(record);
    return record;
  }

  @override
  Future<void> deleteRecord(String id) async {
    if (delay > Duration.zero) await Future.delayed(delay);
    _records.removeWhere((record) => record.id == id);
  }
}
