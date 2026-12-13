import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../database/database_helper.dart';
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

  final List<MonitoringRecord> _builtInRecords;
  final Map<String, List<MonitoringRecord>> _personalByUser = {};
  final Duration delay;
  final bool _useDatabase;
  String _userId = DatabaseHelper.demoUserId;
  int _idSeed = 0;

  InMemoryMonitoringRecordRepository({
    List<MonitoringRecord>? initialRecords,
    this.delay = const Duration(milliseconds: 80),
  })  : _useDatabase = initialRecords == null,
        _builtInRecords = List<MonitoringRecord>.from(
          initialRecords ?? _buildDefaultSampleRecords(),
        );

  static final Set<String> _builtInAppIds =
      _buildAppPlantRecords().map((r) => r.id).toSet();

  String get userId => _userId;

  bool isBuiltInRecord(String id) =>
      _userId != DatabaseHelper.demoUserId && _builtInAppIds.contains(id);

  /// Mengganti akun aktif sambil mempertahankan data bawaan terpisah dari data pribadi per user.
  void setUserId(String userId) {
    if (_userId == userId) return;
    _userId = userId;
  }

  String _generateRecordId() =>
      'rec_${DateTime.now().microsecondsSinceEpoch}_${++_idSeed}';

  static List<MonitoringRecord> _buildAppPlantRecords() {
    return [
      MonitoringRecord(
        id: 'rec_plt01_02',
        plantId: 'plt_01',
        date: DateTime(2026, 10, 6, 14, 30),
        note: 'Bercak cincin aktif mulai muncul di 2 helai daun bawah, sedang disemprot fungisida.',
        status: RecordStatus.worsened,
        linkedScanId: 'scan-1',
        conditionLabel: 'Early Blight',
        createdAt: DateTime(2026, 10, 6, 14, 30),
      ),
      MonitoringRecord(
        id: 'rec_plt01_01',
        plantId: 'plt_01',
        date: DateTime(2026, 9, 20, 11, 15),
        note: 'Tanaman tumbuh stabil pada fase vegetatif.',
        status: RecordStatus.same,
        linkedScanId: 'scan-4',
        conditionLabel: 'Daun Sehat',
        createdAt: DateTime(2026, 9, 20, 11, 15),
      ),
      MonitoringRecord(
        id: 'rec_plt02_02',
        plantId: 'plt_02',
        date: DateTime(2026, 10, 4, 9, 30),
        note: 'Daun hijau segar, batang kokoh tanpa gejala penyakit.',
        status: RecordStatus.improved,
        linkedScanId: 'scan-2',
        conditionLabel: 'Daun Sehat',
        createdAt: DateTime(2026, 10, 4, 9, 30),
      ),
      MonitoringRecord(
        id: 'rec_plt02_01',
        plantId: 'plt_02',
        date: DateTime(2026, 9, 15, 9, 0),
        note: 'Pertumbuhan tunas baru optimal.',
        status: RecordStatus.same,
        linkedScanId: 'scan-6',
        conditionLabel: 'Daun Sehat',
        createdAt: DateTime(2026, 9, 15, 9, 0),
      ),
      MonitoringRecord(
        id: 'rec_plt03_02',
        plantId: 'plt_03',
        date: DateTime(2026, 10, 1, 16, 45),
        note: 'Lesi basah melebar pasca hujan, dilakukan isolasi & sanitasi daun.',
        status: RecordStatus.worsened,
        linkedScanId: 'scan-3',
        conditionLabel: 'Late Blight',
        createdAt: DateTime(2026, 10, 1, 16, 45),
      ),
      MonitoringRecord(
        id: 'rec_plt03_01',
        plantId: 'plt_03',
        date: DateTime(2026, 9, 12, 15, 30),
        note: 'Gejala awal bercak coklat di tepi daun bawah.',
        status: RecordStatus.same,
        linkedScanId: 'scan-7',
        conditionLabel: 'Early Blight',
        createdAt: DateTime(2026, 9, 12, 15, 30),
      ),
      MonitoringRecord(
        id: 'rec_plt04_02',
        plantId: 'plt_04',
        date: DateTime(2026, 10, 3, 10, 30),
        note: 'Pemulihan berhasil, seluruh daun kembali bersih dan sehat.',
        status: RecordStatus.improved,
        linkedScanId: 'scan-5',
        conditionLabel: 'Daun Sehat',
        createdAt: DateTime(2026, 10, 3, 10, 30),
      ),
      MonitoringRecord(
        id: 'rec_plt04_01',
        plantId: 'plt_04',
        date: DateTime(2026, 9, 18, 10, 30),
        note: 'Ditemukan bercak ringan, langsung dilakukan pemangkasan dan penyemprotan preventif.',
        status: RecordStatus.same,
        linkedScanId: 'scan-8',
        conditionLabel: 'Early Blight',
        createdAt: DateTime(2026, 9, 18, 10, 30),
      ),
    ];
  }

  static List<MonitoringRecord> _buildDefaultSampleRecords() {
    final now = DateTime.now();

    return [
      ..._buildAppPlantRecords(),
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

  Future<void> _seedBuiltInAppRecordsIfNeeded() async {
    final alreadySeeded =
        await DatabaseHelper.instance.getMeta('seeded_monitoring_records');
    if (alreadySeeded == '1') return;

    final plantRows = await DatabaseHelper.instance.queryWhere(
      'plants',
      where: 'user_id = ?',
      whereArgs: [DatabaseHelper.demoUserId],
    );
    if (plantRows.isEmpty) return;
    final plantIds = plantRows.map((r) => r['id'] as String).toSet();

    final existingRows = await DatabaseHelper.instance.queryWhere(
      'monitoring_records',
      where: 'user_id = ?',
      whereArgs: [DatabaseHelper.demoUserId],
    );
    final existingIds = existingRows.map((r) => r['id'] as String).toSet();

    for (final rec in _buildAppPlantRecords()) {
      if (!existingIds.contains(rec.id) && plantIds.contains(rec.plantId)) {
        await DatabaseHelper.instance.insertIgnore(
          'monitoring_records',
          _recordToRow(rec, userIdOverride: DatabaseHelper.demoUserId),
        );
      }
    }
    await DatabaseHelper.instance.setMeta('seeded_monitoring_records', '1');
  }

  Map<String, dynamic> _recordToRow(
    MonitoringRecord record, {
    String? userIdOverride,
  }) {
    return {
      'id': record.id,
      'user_id': userIdOverride ?? _userId,
      'plant_id': record.plantId,
      'scan_id': record.linkedScanId,
      'record_date': record.date.toIso8601String(),
      'condition': record.conditionLabel ?? '',
      'notes': record.note,
      'progress_status': record.status.name,
      'next_check_at': null,
    };
  }

  MonitoringRecord _recordFromRow(Map<String, dynamic> row) {
    final recordDate =
        DateTime.tryParse((row['record_date'] as String?) ?? '') ??
            DateTime.now();
    final condition = (row['condition'] as String?) ?? '';
    final statusName = (row['progress_status'] as String?) ?? '';
    return MonitoringRecord(
      id: row['id'] as String,
      plantId: row['plant_id'] as String,
      date: recordDate,
      note: (row['notes'] as String?) ?? '',
      status: RecordStatus.values.firstWhere(
        (e) => e.name == statusName,
        orElse: () => RecordStatus.same,
      ),
      linkedScanId: row['scan_id'] as String?,
      conditionLabel: condition.isNotEmpty ? condition : null,
      createdAt: recordDate,
    );
  }

  List<MonitoringRecord> _memoryRecordsForPlant(String plantId) {
    final personal = (_personalByUser[_userId] ?? const <MonitoringRecord>[])
        .where((r) => r.plantId == plantId);
    if (!_useDatabase) {
      return [..._builtInRecords.where((r) => r.plantId == plantId), ...personal];
    }
    return [
      ...personal,
      ..._builtInRecords.where((r) => r.plantId == plantId),
    ];
  }

  @override
  Future<List<MonitoringRecord>> getRecords(String plantId) async {
    if (delay > Duration.zero) await Future.delayed(delay);
    if (!kIsWeb && _useDatabase) {
      try {
        await _seedBuiltInAppRecordsIfNeeded();
        final rows = await DatabaseHelper.instance.queryWhere(
          'monitoring_records',
          where: 'plant_id = ? AND user_id IN (?, ?)',
          whereArgs: [plantId, DatabaseHelper.demoUserId, _userId],
          orderBy: 'record_date DESC',
        );
        final dbRecords = rows.map(_recordFromRow).toList();
        if (dbRecords.isNotEmpty) {
          return List.unmodifiable(sortRecordsNewestFirst(dbRecords));
        }
      } catch (_) {}
    }
    return List.unmodifiable(sortRecordsNewestFirst(_memoryRecordsForPlant(plantId)));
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
    if (!kIsWeb && _useDatabase) {
      try {
        final rows = await DatabaseHelper.instance.queryWhere(
          'monitoring_records',
          where: 'id = ? AND user_id IN (?, ?)',
          whereArgs: [id, DatabaseHelper.demoUserId, _userId],
        );
        if (rows.isNotEmpty) {
          return _recordFromRow(rows.first);
        }
      } catch (_) {}
    }
    final personal = _personalByUser[_userId] ?? const <MonitoringRecord>[];
    for (final record in personal) {
      if (record.id == id) return record;
    }
    for (final record in _builtInRecords) {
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
    if (!_useDatabase) {
      _builtInRecords.removeWhere((existing) => existing.id == toSave.id);
      _builtInRecords.add(toSave);
    } else {
      final list = _personalByUser.putIfAbsent(_userId, () => <MonitoringRecord>[]);
      list.removeWhere((existing) => existing.id == toSave.id);
      list.add(toSave);
    }

    if (!kIsWeb && _useDatabase) {
      try {
        final plantRows = await DatabaseHelper.instance.queryWhere(
          'plants',
          where: 'id = ? AND user_id IN (?, ?)',
          whereArgs: [toSave.plantId, DatabaseHelper.demoUserId, _userId],
        );
        if (plantRows.isNotEmpty) {
          await DatabaseHelper.instance.insert(
            'monitoring_records',
            _recordToRow(toSave),
          );
        }
      } catch (_) {}
    }
    return toSave;
  }

  @override
  Future<MonitoringRecord> updateRecord(MonitoringRecord record) async {
    if (delay > Duration.zero) await Future.delayed(delay);

    late final MonitoringRecord result;
    if (!_useDatabase || _builtInAppIds.contains(record.id)) {
      final index =
          _builtInRecords.indexWhere((existing) => existing.id == record.id);
      if (index >= 0) {
        final existing = _builtInRecords[index];
        result = record.copyWith(
          id: existing.id,
          plantId: existing.plantId,
          createdAt: existing.createdAt,
        );
        _builtInRecords[index] = result;
      } else {
        _builtInRecords.add(record);
        result = record;
      }
      if (!kIsWeb && _useDatabase) {
        try {
          await DatabaseHelper.instance.updateWhere(
            'monitoring_records',
            _recordToRow(result, userIdOverride: DatabaseHelper.demoUserId),
            where: 'id = ? AND user_id IN (?, ?)',
            whereArgs: [result.id, DatabaseHelper.demoUserId, _userId],
          );
        } catch (_) {}
      }
      return result;
    }

    final personalList =
        _personalByUser.putIfAbsent(_userId, () => <MonitoringRecord>[]);
    final index = personalList.indexWhere((existing) => existing.id == record.id);
    if (index >= 0) {
      final existing = personalList[index];
      result = record.copyWith(
        id: existing.id,
        plantId: existing.plantId,
        createdAt: existing.createdAt,
      );
      personalList[index] = result;
    } else {
      personalList.add(record);
      result = record;
    }

    if (!kIsWeb) {
      try {
        final existingRows = await DatabaseHelper.instance.queryWhere(
          'monitoring_records',
          where: 'id = ? AND user_id = ?',
          whereArgs: [result.id, _userId],
        );
        if (existingRows.isNotEmpty) {
          await DatabaseHelper.instance.updateWhere(
            'monitoring_records',
            _recordToRow(result),
            where: 'id = ? AND user_id = ?',
            whereArgs: [result.id, _userId],
          );
        } else {
          final plantRows = await DatabaseHelper.instance.queryWhere(
            'plants',
            where: 'id = ? AND user_id IN (?, ?)',
            whereArgs: [result.plantId, DatabaseHelper.demoUserId, _userId],
          );
          if (plantRows.isNotEmpty) {
            await DatabaseHelper.instance.insert(
              'monitoring_records',
              _recordToRow(result),
            );
          }
        }
      } catch (_) {}
    }
    return result;
  }

  @override
  Future<void> deleteRecord(String id) async {
    if (delay > Duration.zero) await Future.delayed(delay);

    _builtInRecords.removeWhere((record) => record.id == id);
    if (!_useDatabase) {
      return;
    }

    _personalByUser[_userId]?.removeWhere((record) => record.id == id);
    if (!kIsWeb) {
      try {
        await DatabaseHelper.instance.deleteWhere(
          'monitoring_records',
          where: 'id = ? AND user_id IN (?, ?)',
          whereArgs: [id, DatabaseHelper.demoUserId, _userId],
        );
      } catch (_) {}
    }
  }
}
