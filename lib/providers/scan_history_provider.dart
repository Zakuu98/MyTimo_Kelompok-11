import 'package:flutter/material.dart';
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
    return item;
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
  }

  /// Menghapus riwayat pemindaian
  void deleteScan(String id) {
    _deletedIds.add(id);
    _items.removeWhere((e) => e.id == id);
    _addedItems.removeWhere((e) => e.id == id);
    notifyListeners();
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
