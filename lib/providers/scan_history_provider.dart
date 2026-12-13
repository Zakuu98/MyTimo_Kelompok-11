import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/scan_history_model.dart';

/// Shared Provider untuk Riwayat Pemindaian (Modul 1 -> Riwayat -> Monitoring).
/// Menyimpan hasil scan bawaan MyTimo + riwayat pribadi per akun (`user_id`).
class ScanHistoryProvider extends ChangeNotifier {
  static final List<ScanHistoryItem> _builtInItems = [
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
      id: 'scan-5',
      plantId: 'plt_04',
      title: 'Daun Sehat (97.8%)',
      plantName: 'Tomat Sayur Blok C',
      dateTimeText: '03 Okt 2026, 10:15',
      status: 'Sehat',
      diseaseName: 'Daun Sehat',
      confidence: 97.8,
      imageAsset: 'assets/images/hero_tomatoes.webp',
      date: DateTime(2026, 10, 3, 10, 15),
      notes: 'Daun baru tumbuh bersih dan sehat setelah perawatan.',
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
      id: 'scan-8',
      plantId: 'plt_04',
      title: 'Early Blight (91.5%)',
      plantName: 'Tomat Sayur Blok C',
      dateTimeText: '18 Sep 2026, 10:15',
      status: 'Sedang',
      diseaseName: 'Early Blight',
      confidence: 91.5,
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
    ScanHistoryItem(
      id: 'scan-7',
      plantId: 'plt_03',
      title: 'Early Blight (86.0%)',
      plantName: 'Tomat Mawar Bedeng 4',
      dateTimeText: '12 Sep 2026, 15:10',
      status: 'Sedang',
      diseaseName: 'Early Blight',
      confidence: 86.0,
      imageAsset: 'assets/custom_assets/images/jamur_septoria.png',
      date: DateTime(2026, 9, 12, 15, 10),
      notes: 'Gejala awal bercak coklat pada daun bawah.',
    ),
  ];

  static final Set<String> builtInScanIds =
      _builtInItems.map((e) => e.id).toSet();

  late List<ScanHistoryItem> _items;
  final Map<String, List<ScanHistoryItem>> _personalByUser = {};
  final List<ScanHistoryItem> _addedItems = [];
  final Set<String> _deletedIds = {};
  final Map<String, String> _updatedNotes = {};
  String _userId = DatabaseHelper.demoUserId;

  ScanHistoryProvider() {
    _items = List<ScanHistoryItem>.from(_builtInItems);
    initFromDatabase();
  }

  String get userId => _userId;

  final List<ScanHistoryItem> _builtInItemsState =
      List<ScanHistoryItem>.from(_builtInItems);

  bool isBuiltInScan(String id) => builtInScanIds.contains(id);

  List<ScanHistoryItem> _composeVisibleItems(String userId) {
    if (userId == DatabaseHelper.demoUserId) {
      return List<ScanHistoryItem>.from(_builtInItemsState);
    }
    final personal = _personalByUser[userId] ?? const <ScanHistoryItem>[];
    return <ScanHistoryItem>[...personal, ..._builtInItemsState];
  }

  /// Mengganti akun aktif: mempertahankan scan bawaan + memuat riwayat scan pribadi akun tersebut.
  Future<void> syncUser(String userId) async {
    if (_userId == userId) return;
    _userId = userId;
    _addedItems
      ..clear()
      ..addAll(_personalByUser[userId] ?? const <ScanHistoryItem>[]);
    _deletedIds.clear();
    _updatedNotes.clear();
    _items = _composeVisibleItems(userId);
    notifyListeners();
    await initFromDatabase();
  }

  /// Muat riwayat scan bawaan & pribadi dari SQLite tanpa menghapus/mereset data bawaan yang sudah tersimpan.
  Future<void> initFromDatabase() async {
    if (kIsWeb) return;
    try {
      await _seedBuiltInScansIfNeeded();

      final rows = await DatabaseHelper.instance.queryWhere(
        'scan_history',
        where: 'user_id IN (?, ?)',
        whereArgs: [DatabaseHelper.demoUserId, _userId],
        orderBy: 'scanned_at DESC',
      );

      final personalLoaded = <ScanHistoryItem>[];
      final builtInLoaded = <ScanHistoryItem>[];
      for (final row in rows) {
        final item = _scanFromRow(row);
        final rowUserId = (row['user_id'] as String?) ?? DatabaseHelper.demoUserId;
        if (rowUserId == DatabaseHelper.demoUserId) {
          builtInLoaded.add(item);
        } else {
          personalLoaded.add(item);
        }
      }

      if (_userId != DatabaseHelper.demoUserId) {
        _personalByUser[_userId] = personalLoaded;
      }

      _builtInItemsState
        ..clear()
        ..addAll(builtInLoaded);

      _items = <ScanHistoryItem>[
        ...personalLoaded,
        ...builtInLoaded,
      ];
      _addedItems
        ..clear()
        ..addAll(
          _userId == DatabaseHelper.demoUserId
              ? _items.where((item) => !builtInScanIds.contains(item.id))
              : personalLoaded,
        );
      notifyListeners();
    } catch (_) {
      // Fallback aman saat berjalan di lingkungan unit/widget test tanpa sqflite
    }
  }

  Future<void> _seedBuiltInScansIfNeeded() async {
    final alreadySeeded = await DatabaseHelper.instance.getMeta('seeded_scans');
    if (alreadySeeded == '1') return;

    var plantRows = await DatabaseHelper.instance.queryWhere(
      'plants',
      where: 'user_id = ?',
      whereArgs: [DatabaseHelper.demoUserId],
    );
    if (plantRows.isEmpty) {
      await Future.delayed(const Duration(milliseconds: 120));
      plantRows = await DatabaseHelper.instance.queryWhere(
        'plants',
        where: 'user_id = ?',
        whereArgs: [DatabaseHelper.demoUserId],
      );
    }
    final existingPlantIds = plantRows.map((r) => r['id'] as String).toSet();
    if (existingPlantIds.isEmpty) return;

    final existingScanRows = await DatabaseHelper.instance.queryWhere(
      'scan_history',
      where: 'user_id = ?',
      whereArgs: [DatabaseHelper.demoUserId],
    );
    final existingScanIds =
        existingScanRows.map((r) => r['id'] as String).toSet();

    for (final item in _builtInItems) {
      if (!existingScanIds.contains(item.id) &&
          existingPlantIds.contains(item.plantId)) {
        await DatabaseHelper.instance.insertIgnore(
          'scan_history',
          _scanToRow(item, userIdOverride: DatabaseHelper.demoUserId),
        );
      }
    }
    await DatabaseHelper.instance.setMeta('seeded_scans', '1');
  }

  Map<String, dynamic> _scanToRow(
    ScanHistoryItem item, {
    String? userIdOverride,
    String inputSource = 'camera',
  }) {
    return {
      'id': item.id,
      'user_id': userIdOverride ?? _userId,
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
    if (_userId != DatabaseHelper.demoUserId) {
      final personalList =
          _personalByUser.putIfAbsent(_userId, () => <ScanHistoryItem>[]);
      personalList.insert(0, item);
    }
    notifyListeners();
    _insertScanToDb(item);
    return item;
  }

  Future<void> _insertScanToDb(ScanHistoryItem item) async {
    if (kIsWeb) return;
    try {
      var effectiveItem = item;
      var resolvedPlantId = item.plantId;
      if (resolvedPlantId.isEmpty) {
        final existingByName = await DatabaseHelper.instance.queryWhere(
          'plants',
          where: 'LOWER(name) = ? AND user_id IN (?, ?)',
          whereArgs: [
            item.plantName.toLowerCase(),
            DatabaseHelper.demoUserId,
            _userId,
          ],
        );
        if (existingByName.isNotEmpty) {
          resolvedPlantId = existingByName.first['id'] as String;
        } else {
          resolvedPlantId = 'plt_scan_${DateTime.now().millisecondsSinceEpoch}';
        }
        effectiveItem = item.copyWith(plantId: resolvedPlantId);
      }

      final plantRows = await DatabaseHelper.instance.queryWhere(
        'plants',
        where: 'id = ? AND user_id IN (?, ?)',
        whereArgs: [resolvedPlantId, DatabaseHelper.demoUserId, _userId],
      );
      if (plantRows.isEmpty) {
        final nowStr = DateTime.now().toIso8601String();
        await DatabaseHelper.instance.insert('plants', {
          'id': resolvedPlantId,
          'user_id': _userId,
          'name': effectiveItem.plantName,
          'variety': '',
          'hst': 1,
          'location': 'Lahan Utama',
          'status': effectiveItem.status == 'Sedang'
              ? 'Perlu Rawat'
              : effectiveItem.status,
          'badge_text': effectiveItem.diseaseName,
          'image_path': effectiveItem.imageAsset,
          'is_new': 0,
          'created_at': nowStr,
          'updated_at': nowStr,
        });
      }
      await DatabaseHelper.instance
          .insert('scan_history', _scanToRow(effectiveItem));
    } catch (_) {}
  }

  /// Memperbarui catatan riwayat pemindaian (termasuk data bawaan untuk kebutuhan pengujian)
  bool updateScanNote(String id, String newNote) {
    _updatedNotes[id] = newNote;
    final index = _items.indexWhere((e) => e.id == id);
    if (index == -1) return false;
    _items[index] = _items[index].copyWith(notes: newNote);

    final builtInIdx = _builtInItemsState.indexWhere((e) => e.id == id);
    if (builtInIdx != -1) {
      _builtInItemsState[builtInIdx] =
          _builtInItemsState[builtInIdx].copyWith(notes: newNote);
    }

    final addedIdx = _addedItems.indexWhere((e) => e.id == id);
    if (addedIdx != -1) {
      _addedItems[addedIdx] = _addedItems[addedIdx].copyWith(notes: newNote);
    }
    final personalList = _personalByUser[_userId];
    if (personalList != null) {
      final pIdx = personalList.indexWhere((e) => e.id == id);
      if (pIdx != -1) {
        personalList[pIdx] = personalList[pIdx].copyWith(notes: newNote);
      }
    }
    notifyListeners();
    _updateScanNoteInDb(id, newNote);
    return true;
  }

  Future<void> _updateScanNoteInDb(String id, String newNote) async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.updateWhere(
        'scan_history',
        {'notes': newNote},
        where: 'id = ? AND user_id IN (?, ?)',
        whereArgs: [id, DatabaseHelper.demoUserId, _userId],
      );
    } catch (_) {}
  }

  /// Menghapus riwayat pemindaian (termasuk data bawaan untuk kebutuhan pengujian)
  bool deleteScan(String id) {
    final before = _items.length;
    _deletedIds.add(id);
    _items.removeWhere((e) => e.id == id);
    _builtInItemsState.removeWhere((e) => e.id == id);
    _addedItems.removeWhere((e) => e.id == id);
    _personalByUser[_userId]?.removeWhere((e) => e.id == id);
    if (_items.length == before) return false;
    notifyListeners();
    _deleteScanFromDb(id);
    return true;
  }

  Future<void> _deleteScanFromDb(String id) async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.deleteWhere(
        'scan_history',
        where: 'id = ? AND user_id IN (?, ?)',
        whereArgs: [id, DatabaseHelper.demoUserId, _userId],
      );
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
