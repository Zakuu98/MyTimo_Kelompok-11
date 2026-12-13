import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/plant_model.dart';

/// Provider data untuk Halaman Daftar Tanaman (plant_list)
/// Mengelola daftar tanaman, filter chip ('Semua', 'Sehat', 'Perlu Rawat', 'Parah'),
/// pencarian, serta transisi antara State Data Dummy & State Kosong (Empty State).
class PlantProvider extends ChangeNotifier {
  // Data dummy awal sesuai Figma Frame: plant_list
  static const List<PlantModel> _initialDummyPlants = [
    PlantModel(
      id: 'plt_01',
      name: 'Tomat Cherry Blok A',
      variety: 'Cherry Tropis',
      hst: 63,
      location: 'Greenhouse 1 • Rak B3',
      status: 'Perlu Rawat',
      badgeText: 'Early Blight',
      imagePath: 'assets/custom_assets/images/jamur_septoria.png',
      plantingDate: '05 Agustus 2026',
      notes: 'Daun bawah mulai membaik pasca pemangkasan.',
    ),
    PlantModel(
      id: 'plt_02',
      name: 'Tomat Servo Bedeng 1',
      variety: 'Servo F1',
      hst: 25,
      location: 'Lahan Terbuka • Bedeng 01',
      status: 'Sehat',
      badgeText: 'Sehat',
      imagePath: 'assets/images/hero_tomatoes.webp',
    ),
    PlantModel(
      id: 'plt_03',
      name: 'Tomat Mawar Bedeng 4',
      variety: 'Mawar Lokal',
      hst: 50,
      location: 'Lahan Terbuka • Bedeng 04',
      status: 'Parah',
      badgeText: 'Late Blight',
      imagePath: 'assets/custom_assets/images/jamur_septoria.png',
    ),
    PlantModel(
      id: 'plt_04',
      name: 'Tomat Sayur Blok C',
      variety: 'Gustavi F1',
      hst: 22,
      location: 'Lahan Timur • Bedeng 02',
      status: 'Sehat',
      badgeText: 'Sehat',
      imagePath: 'assets/images/hero_tomatoes.webp',
    ),
  ];

  late List<PlantModel> _plants;
  String _searchQuery = '';
  String _selectedFilter = 'Semua';

  PlantProvider() {
    _plants = List<PlantModel>.from(_initialDummyPlants);
    initFromDatabase();
  }

  /// Muat data tanaman dari SQLite; seed data dummy awal jika tabel masih kosong.
  Future<void> initFromDatabase() async {
    if (kIsWeb) return;
    try {
      final rows = await DatabaseHelper.instance.queryAll(
        'plants',
        orderBy: 'created_at DESC',
      );
      if (rows.isEmpty) {
        final baseTime = DateTime.now();
        for (var i = 0; i < _initialDummyPlants.length; i++) {
          final timestamp =
              baseTime.subtract(Duration(seconds: i)).toIso8601String();
          await DatabaseHelper.instance.insert(
            'plants',
            _plantToRow(
              _initialDummyPlants[i],
              createdAt: timestamp,
              updatedAt: timestamp,
            ),
          );
        }
        return;
      }

      _plants = rows.map(_plantFromRow).toList();
      notifyListeners();
    } catch (_) {
      // Fallback aman saat berjalan di lingkungan unit/widget test tanpa sqflite
    }
  }

  Map<String, dynamic> _plantToRow(
    PlantModel plant, {
    String? createdAt,
    required String updatedAt,
  }) {
    return {
      'id': plant.id,
      'name': plant.name,
      'variety': plant.variety,
      'hst': plant.hst,
      'location': plant.location,
      'status': plant.status,
      'badge_text': plant.badgeText,
      'image_path': plant.imagePath,
      'is_new': plant.isNew ? 1 : 0,
      'planting_date': plant.plantingDate,
      'notes': plant.notes,
      'created_at': ?createdAt,
      'updated_at': updatedAt,
    };
  }

  PlantModel _plantFromRow(Map<String, dynamic> row) {
    return PlantModel(
      id: row['id'] as String,
      name: row['name'] as String,
      variety: (row['variety'] as String?) ?? '',
      hst: (row['hst'] as int?) ?? 1,
      location: row['location'] as String,
      status: (row['status'] as String?) ?? 'Belum Dipindai',
      badgeText: (row['badge_text'] as String?) ?? 'Belum Scan',
      imagePath: (row['image_path'] as String?) ?? '',
      isNew: (row['is_new'] as int?) == 1,
      plantingDate: row['planting_date'] as String?,
      notes: row['notes'] as String?,
    );
  }

  List<PlantModel> get plants => List.unmodifiable(_plants);
  String get searchQuery => _searchQuery;
  String get selectedFilter => _selectedFilter;

  /// Daftar tanaman yang sudah difilter berdasarkan pencarian teks dan chip status
  List<PlantModel> get filteredPlants {
    return _plants.where((plant) {
      // 1. Pencarian teks
      final query = _searchQuery.trim().toLowerCase();
      final matchesQuery = query.isEmpty ||
          plant.name.toLowerCase().contains(query) ||
          plant.variety.toLowerCase().contains(query) ||
          plant.location.toLowerCase().contains(query) ||
          plant.badgeText.toLowerCase().contains(query);

      // 2. Filter chip
      final filter = _selectedFilter.toLowerCase();
      final matchesFilter = filter == 'semua' ||
          plant.status.toLowerCase() == filter;

      return matchesQuery && matchesFilter;
    }).toList();
  }

  /// Menghitung jumlah tanaman berdasarkan filter
  int countByFilter(String filter) {
    final f = filter.toLowerCase();
    if (f == 'semua') return _plants.length;
    return _plants.where((p) => p.status.toLowerCase() == f).length;
  }

  void setSearchQuery(String query) {
    if (_searchQuery != query) {
      _searchQuery = query;
      notifyListeners();
    }
  }

  void setSelectedFilter(String filter) {
    if (_selectedFilter != filter) {
      _selectedFilter = filter;
      notifyListeners();
    }
  }

  /// Tambah tanaman baru
  void addPlant(PlantModel plant) {
    _plants.insert(0, plant);
    notifyListeners();
    _insertPlantToDb(plant);
  }

  Future<void> _insertPlantToDb(PlantModel plant) async {
    if (kIsWeb) return;
    try {
      final now = DateTime.now().toIso8601String();
      await DatabaseHelper.instance.insert(
        'plants',
        _plantToRow(plant, createdAt: now, updatedAt: now),
      );
    } catch (_) {}
  }

  /// Perbarui data tanaman yang sudah ada
  void updatePlant(PlantModel updatedPlant) {
    final index = _plants.indexWhere((p) => p.id == updatedPlant.id);
    if (index != -1) {
      _plants[index] = updatedPlant;
      notifyListeners();
      _updatePlantInDb(updatedPlant);
    }
  }

  Future<void> _updatePlantInDb(PlantModel plant) async {
    if (kIsWeb) return;
    try {
      final now = DateTime.now().toIso8601String();
      await DatabaseHelper.instance.updateById(
        'plants',
        plant.id,
        _plantToRow(plant, updatedAt: now),
      );
    } catch (_) {}
  }

  /// Hapus tanaman tertentu
  void deletePlant(String id) {
    _plants.removeWhere((p) => p.id == id);
    notifyListeners();
    _deletePlantFromDb(id);
  }

  Future<void> _deletePlantFromDb(String id) async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.deleteById('plants', id);
    } catch (_) {}
  }

  /// Kosongkan semua data tanaman (untuk testing Empty State / User baru)
  void clearAllPlants() {
    _plants.clear();
    notifyListeners();
    _clearPlantsInDb();
  }

  Future<void> _clearPlantsInDb() async {
    if (kIsWeb) return;
    try {
      final db = await DatabaseHelper.instance.database;
      await db.delete('plants');
    } catch (_) {}
  }

  /// Kembalikan data dummy awal
  void resetToDefault() {
    _plants = List<PlantModel>.from(_initialDummyPlants);
    _searchQuery = '';
    _selectedFilter = 'Semua';
    notifyListeners();
    _resetPlantsInDb();
  }

  Future<void> _resetPlantsInDb() async {
    if (kIsWeb) return;
    try {
      final db = await DatabaseHelper.instance.database;
      await db.delete('plants');
      final baseTime = DateTime.now();
      for (var i = 0; i < _initialDummyPlants.length; i++) {
        final timestamp =
            baseTime.subtract(Duration(seconds: i)).toIso8601String();
        await DatabaseHelper.instance.insert(
          'plants',
          _plantToRow(
            _initialDummyPlants[i],
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        );
      }
    } catch (_) {}
  }

  /// Compatibility getter untuk modul monitoring rekan tim
  List<PlantModel> get allPlants => List.unmodifiable(_plants);

  /// Compatibility method untuk modul monitoring rekan tim
  List<dynamic> getScansForPlant(String plantId) => const [];
}
