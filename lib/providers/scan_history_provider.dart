import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/scan_history_model.dart';

/// Shared Provider untuk Riwayat Pemindaian (Modul 1 → Riwayat → Monitoring).
/// Menyimpan hasil scan secara lokal di state frontend dan terhubung ke tanaman via [plantId].
class ScanHistoryProvider extends ChangeNotifier {
  static final List<ScanHistoryItem> _initialDummyItems = [
    ScanHistoryItem(
      id: 'scan-1',
      plantId: 'plt_01',
      title: 'Early Blight (94.2%)',
      plantName: 'Tomat Cherry Blok A',
      dateTimeText: '06 Okt 2026, 14:20',
      status: 'Sedang',
      diseaseName: 'Early Blight',
      confidence: 94.2,
      imageAsset: 'assets/custom_assets/images/jamur_septoria.png',
      date: DateTime(2026, 10, 6, 14, 20),
      notes: 'Bercak baru muncul di 2 helai daun bagian bawah.',
    ),
    ScanHistoryItem(
      id: 'scan-2',
      plantId: 'plt_02',
      title: 'Daun Sehat (98.0%)',
      plantName: 'Tomat Servo Bedeng 1',
      dateTimeText: '04 Okt 2026, 09:15',
      status: 'Sehat',
      diseaseName: 'Daun Sehat',
      confidence: 98.0,
      imageAsset: 'assets/images/hero_tomatoes.webp',
      date: DateTime(2026, 10, 4, 9, 15),
      notes: 'Daun hijau segar, tidak ada bercak jamur.',
    ),
    ScanHistoryItem(
      id: 'scan-3',
      plantId: 'plt_03',
      title: 'Late Blight (89.5%)',
      plantName: 'Tomat Mawar Bedeng 4',
      dateTimeText: '01 Okt 2026, 16:30',
      status: 'Parah',
      diseaseName: 'Late Blight',
      confidence: 89.5,
      imageAsset: 'assets/custom_assets/images/jamur_septoria.png',
      date: DateTime(2026, 10, 1, 16, 30),
      notes: 'Bercak basah melebar di tepi daun setelah hujan.',
    ),
    ScanHistoryItem(
      id: 'scan-4',
      plantId: 'plt_01',
      title: 'Daun Sehat (99.1%)',
      plantName: 'Tomat Cherry Blok A',
      dateTimeText: '20 Sep 2026, 11:00',
      status: 'Sehat',
      diseaseName: 'Daun Sehat',
      confidence: 99.1,
      imageAsset: 'assets/images/hero_tomatoes.webp',
      date: DateTime(2026, 9, 20, 11, 0),
      notes: 'Kondisi awal vegetatif sehat.',
    ),
    ScanHistoryItem(
      id: 'scan-5',
      plantId: 'plt_04',
      title: 'Early Blight (92.5%)',
      plantName: 'Tomat Sayur Blok C',
      dateTimeText: '18 Sep 2026, 10:15',
      status: 'Sedang',
      diseaseName: 'Early Blight',
      confidence: 92.5,
      imageAsset: 'assets/custom_assets/images/jamur_septoria.png',
      date: DateTime(2026, 9, 18, 10, 15),
      notes: 'Ditemukan bercak ringan pada 1 daun tua.',
    ),
    ScanHistoryItem(
      id: 'scan-6',
      plantId: 'plt_02',
      title: 'Daun Sehat (97.4%)',
      plantName: 'Tomat Servo Bedeng 1',
      dateTimeText: '15 Sep 2026, 08:40',
      status: 'Sehat',
      diseaseName: 'Daun Sehat',
      confidence: 97.4,
      imageAsset: 'assets/images/hero_tomatoes.webp',
      date: DateTime(2026, 9, 15, 8, 40),
      notes: 'Pertumbuhan tunas baik.',
    ),
  ];

  late List<ScanHistoryItem> _items;
  final List<ScanHistoryItem> _addedItems = [];
  final Set<String> _deletedIds = {};
  final Map<String, String> _updatedNotes = {};

  ScanHistoryProvider() {
    _items = List<ScanHistoryItem>.from(_initialDummyItems);
    initFromDatabase();
  }

  /// Muat riwayat pemindaian dari SQLite `scan_history`.
  /// Seed data dummy awal jika tabel masih kosong dan tabel `plants` sudah terisi.
  Future<void> initFromDatabase() async {
    if (kIsWeb) return;
    try {
      final rows = await DatabaseHelper.instance.queryAll(
        'scan_history',
        orderBy: 'scanned_at DESC',
      );
      if (rows.isEmpty) {
        var plantRows = await DatabaseHelper.instance.queryAll('plants');
        if (plantRows.isEmpty) {
          await Future.delayed(const Duration(milliseconds: 150));
          plantRows = await DatabaseHelper.instance.queryAll('plants');
        }
        final existingPlantIds =
            plantRows.map((r) => r['id'] as String).toSet();

        for (final item in _initialDummyItems) {
          if (existingPlantIds.contains(item.plantId)) {
            await DatabaseHelper.instance.insert(
              'scan_history',
              _scanToRow(item),
            );
          }
        }
        return;
      }

      final loaded = rows.map(_scanFromRow).toList();
      _items = loaded;
      notifyListeners();
    } catch (_) {
      // Fallback aman saat berjalan di lingkungan unit/widget test tanpa sqflite
    }
  }

  Map<String, dynamic> _scanToRow(
    ScanHistoryItem item, {
    String inputSource = 'camera',
  }) {
    return {
      'id': item.id,
      'plant_id': item.plantId,
      'plant_name': item.plantName,
      'title': item.title,
      'disease_name': item.diseaseName,
      'confidence': item.confidence,
      'status': item.status,
      'image_asset': item.imageAsset,
      'input_source': inputSource,
      'process_status': 'completed',
      'notes': item.notes,
      'scanned_at': item.date.toIso8601String(),
    };
  }

  ScanHistoryItem _scanFromRow(Map<String, dynamic> row) {
    final scannedAt = DateTime.tryParse((row['scanned_at'] as String?) ?? '') ??
        DateTime.now();
    return ScanHistoryItem(
      id: row['id'] as String,
      plantId: (row['plant_id'] as String?) ?? '',
      title: row['title'] as String,
      plantName: row['plant_name'] as String,
      dateTimeText: _formatDateTime(scannedAt),
      status: row['status'] as String,
      diseaseName: row['disease_name'] as String,
      confidence: (row['confidence'] as num).toDouble(),
      imageAsset: row['image_asset'] as String,
      date: scannedAt,
      notes: (row['notes'] as String?) ?? '',
    );
  }

  List<ScanHistoryItem> get items => List.unmodifiable(_items);
  List<ScanHistoryItem> get addedItems => List.unmodifiable(_addedItems);
  Set<String> get deletedIds => Set.unmodifiable(_deletedIds);
  Map<String, String> get updatedNotes => Map.unmodifiable(_updatedNotes);

  int get totalCount => _items.length;

  /// Menambahkan hasil pemindaian baru ke paling atas riwayat
  ScanHistoryItem addScanResult({
    required String plantId,
    required String plantName,
    required String diseaseName,
    required double confidence,
    required String status,
    required String imageAsset,
    String notes = '',
  }) {
    final now = DateTime.now();
    final item = ScanHistoryItem(
      id: 'scan-${now.millisecondsSinceEpoch}',
      plantId: plantId,
      title: '$diseaseName (${confidence.toStringAsFixed(1)}%)',
      plantName: plantName,
      dateTimeText: _formatDateTime(now),
      status: status,
      diseaseName: diseaseName,
      confidence: confidence,
      imageAsset: imageAsset,
      date: now,
      notes: notes,
    );
    _items.insert(0, item);
    _addedItems.insert(0, item);
    notifyListeners();
    _insertScanToDb(item);
    return item;
  }

  Future<void> _insertScanToDb(ScanHistoryItem item) async {
    if (kIsWeb) return;
    try {
      if (item.plantId.isNotEmpty) {
        final plantRows = await DatabaseHelper.instance.queryWhere(
          'plants',
          where: 'id = ?',
          whereArgs: [item.plantId],
        );
        if (plantRows.isEmpty) {
          final nowStr = DateTime.now().toIso8601String();
          await DatabaseHelper.instance.insert('plants', {
            'id': item.plantId,
            'name': item.plantName,
            'variety': '',
            'hst': 1,
            'location': 'Lahan Utama',
            'status': item.status == 'Sedang' ? 'Perlu Rawat' : item.status,
            'badge_text': item.diseaseName,
            'image_path': item.imageAsset,
            'is_new': 0,
            'created_at': nowStr,
            'updated_at': nowStr,
          });
        }
      }
      await DatabaseHelper.instance.insert('scan_history', _scanToRow(item));
    } catch (_) {}
  }

  /// Memperbarui catatan riwayat pemindaian
  void updateScanNote(String id, String newNote) {
    _updatedNotes[id] = newNote;
    final index = _items.indexWhere((e) => e.id == id);
    if (index != -1) {
      _items[index] = _items[index].copyWith(notes: newNote);
    }
    final addedIdx = _addedItems.indexWhere((e) => e.id == id);
    if (addedIdx != -1) {
      _addedItems[addedIdx] = _addedItems[addedIdx].copyWith(notes: newNote);
    }
    notifyListeners();
    _updateScanNoteInDb(id, newNote);
  }

  Future<void> _updateScanNoteInDb(String id, String newNote) async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.updateById(
        'scan_history',
        id,
        {'notes': newNote},
      );
    } catch (_) {}
  }

  /// Menghapus riwayat pemindaian
  void deleteScan(String id) {
    _deletedIds.add(id);
    _items.removeWhere((e) => e.id == id);
    _addedItems.removeWhere((e) => e.id == id);
    notifyListeners();
    _deleteScanFromDb(id);
  }

  Future<void> _deleteScanFromDb(String id) async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.deleteById('scan_history', id);
    } catch (_) {}
  }

  /// Mengambil seluruh riwayat scan milik satu tanaman berdasarkan [plantId] atau [plantName]
  List<ScanHistoryItem> getScansForPlant({
    String? plantId,
    String? plantName,
  }) {
    return _items.where((item) {
      if (plantId != null && plantId.isNotEmpty && item.plantId == plantId) {
        return true;
      }
      if (plantName != null &&
          plantName.isNotEmpty &&
          item.plantName.toLowerCase() == plantName.toLowerCase()) {
        return true;
      }
      return false;
    }).toList();
  }

  int countForPlant({String? plantId, String? plantName}) {
    return getScansForPlant(plantId: plantId, plantName: plantName).length;
  }

  static String _formatDateTime(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final day = dt.day.toString().padLeft(2, '0');
    final month = months[dt.month - 1];
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$day $month ${dt.year}, $hour:$min';
  }
}
