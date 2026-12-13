import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/plant_model.dart';
import '../services/notification_service.dart';

class PlantProvider extends ChangeNotifier {
  static const List<PlantModel> _builtInPlants = [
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

  static final Set<String> builtInPlantIds =
      _builtInPlants.map((p) => p.id).toSet();

  late List<PlantModel> _plants;
  final Map<String, List<PlantModel>> _personalByUser = {};
  String _searchQuery = '';
  String _selectedFilter = 'Semua';
  String _userId = DatabaseHelper.demoUserId;

  PlantProvider() {
    _plants = List<PlantModel>.from(_builtInPlants);
    initFromDatabase();
  }

  String get userId => _userId;

  final List<PlantModel> _builtInPlantsState =
      List<PlantModel>.from(_builtInPlants);

  bool isBuiltInPlant(String id) => builtInPlantIds.contains(id);

  List<PlantModel> _composeVisiblePlants(String userId) {
    if (userId == DatabaseHelper.demoUserId) {
      return List<PlantModel>.from(_builtInPlantsState);
    }
    final personal = _personalByUser[userId] ?? const <PlantModel>[];
    return <PlantModel>[...personal, ..._builtInPlantsState];
  }

  Future<void> syncUser(String userId) async {
    if (_userId == userId) return;
    _userId = userId;
    _searchQuery = '';
    _selectedFilter = 'Semua';
    _plants = _composeVisiblePlants(userId);
    notifyListeners();
    await initFromDatabase();
  }

  Future<void> initFromDatabase() async {
    if (kIsWeb) return;
    try {
      await _seedBuiltInPlantsIfNeeded();

      final rows = await DatabaseHelper.instance.queryWhere(
        'plants',
        where: 'user_id IN (?, ?)',
        whereArgs: [DatabaseHelper.demoUserId, _userId],
        orderBy: 'created_at DESC',
      );

      final personalLoaded = <PlantModel>[];
      final builtInLoaded = <PlantModel>[];
      for (final row in rows) {
        final plant = _plantFromRow(row);
        final rowUserId = (row['user_id'] as String?) ?? DatabaseHelper.demoUserId;
        if (rowUserId == DatabaseHelper.demoUserId) {
          builtInLoaded.add(plant);
        } else {
          personalLoaded.add(plant);
        }
      }

      if (_userId != DatabaseHelper.demoUserId) {
        _personalByUser[_userId] = personalLoaded;
      }

      _builtInPlantsState
        ..clear()
        ..addAll(builtInLoaded);

      _plants = <PlantModel>[
        ...personalLoaded,
        ...builtInLoaded,
      ];
      notifyListeners();
    } catch (_) {
    }
  }

  Future<void> _seedBuiltInPlantsIfNeeded() async {
    final alreadySeeded = await DatabaseHelper.instance.getMeta('seeded_plants');
    if (alreadySeeded == '1') return;

    final existingRows = await DatabaseHelper.instance.queryWhere(
      'plants',
      where: 'user_id = ?',
      whereArgs: [DatabaseHelper.demoUserId],
    );
    final existingIds = existingRows.map((r) => r['id'] as String).toSet();
    final baseTime = DateTime(2026, 9, 1);
    for (var i = 0; i < _builtInPlants.length; i++) {
      final plant = _builtInPlants[i];
      if (!existingIds.contains(plant.id)) {
        final timestamp =
            baseTime.add(Duration(minutes: i)).toIso8601String();
        await DatabaseHelper.instance.insertIgnore(
          'plants',
          _plantToRow(
            plant,
            userIdOverride: DatabaseHelper.demoUserId,
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        );
      }
    }
    await DatabaseHelper.instance.setMeta('seeded_plants', '1');
  }

  Map<String, dynamic> _plantToRow(
    PlantModel plant, {
    String? userIdOverride,
    String? createdAt,
    required String updatedAt,
  }) {
    return {
      'id': plant.id,
      'user_id': userIdOverride ?? _userId,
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

  List<PlantModel> get filteredPlants {
    return _plants.where((plant) {
      final query = _searchQuery.trim().toLowerCase();
      final matchesQuery = query.isEmpty ||
          plant.name.toLowerCase().contains(query) ||
          plant.variety.toLowerCase().contains(query) ||
          plant.location.toLowerCase().contains(query) ||
          plant.badgeText.toLowerCase().contains(query);

      final filter = _selectedFilter.toLowerCase();
      final statusLower = plant.status.toLowerCase();
      final matchesFilter = filter == 'semua' ||
          ((filter == 'perlu rawat' || filter == 'perlu dirawat')
              ? (statusLower == 'perlu rawat' || statusLower == 'parah')
              : statusLower == filter);

      return matchesQuery && matchesFilter;
    }).toList();
  }

  int countByFilter(String filter) {
    final f = filter.toLowerCase();
    if (f == 'semua') return _plants.length;
    if (f == 'perlu rawat' || f == 'perlu dirawat') {
      return _plants.where((p) {
        final s = p.status.toLowerCase();
        return s == 'perlu rawat' || s == 'parah';
      }).length;
    }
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

  void addPlant(PlantModel plant) {
    _plants.insert(0, plant);
    if (_userId != DatabaseHelper.demoUserId) {
      final list = _personalByUser.putIfAbsent(_userId, () => <PlantModel>[]);
      list.insert(0, plant);
    }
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

  bool updatePlant(PlantModel updatedPlant) {
    final index = _plants.indexWhere((p) => p.id == updatedPlant.id);
    if (index == -1) return false;
    _plants[index] = updatedPlant;

    final builtInIdx =
        _builtInPlantsState.indexWhere((p) => p.id == updatedPlant.id);
    if (builtInIdx != -1) {
      _builtInPlantsState[builtInIdx] = updatedPlant;
    }

    final personalList = _personalByUser[_userId];
    if (personalList != null) {
      final pIdx = personalList.indexWhere((p) => p.id == updatedPlant.id);
      if (pIdx != -1) personalList[pIdx] = updatedPlant;
    }
    notifyListeners();
    _updatePlantInDb(updatedPlant);
    return true;
  }

  Future<void> _updatePlantInDb(PlantModel plant) async {
    if (kIsWeb) return;
    try {
      final now = DateTime.now().toIso8601String();
      final isDemoOwner = isBuiltInPlant(plant.id);
      await DatabaseHelper.instance.updateWhere(
        'plants',
        _plantToRow(
          plant,
          userIdOverride: isDemoOwner ? DatabaseHelper.demoUserId : _userId,
          updatedAt: now,
        ),
        where: 'id = ? AND user_id IN (?, ?)',
        whereArgs: [plant.id, DatabaseHelper.demoUserId, _userId],
      );
    } catch (_) {}
  }

  bool deletePlant(String id) {
    final before = _plants.length;
    _plants.removeWhere((p) => p.id == id);
    _builtInPlantsState.removeWhere((p) => p.id == id);
    _personalByUser[_userId]?.removeWhere((p) => p.id == id);
    if (_plants.length == before) return false;
    notifyListeners();
    _deletePlantFromDb(id);
    return true;
  }

  Future<void> _deletePlantFromDb(String id) async {
    if (kIsWeb) return;
    try {
      await NotificationService.instance.cancelForEntity(
        module: 'modul_1',
        entityId: id,
        userId: _userId,
      );
      final notifRows = await DatabaseHelper.instance.queryWhere(
        'notifications',
        where: 'plant_id = ? AND status = ?',
        whereArgs: [id, 'scheduled'],
      );
      for (final row in notifRows) {
        final notifId = (row['id'] as num).toInt();
        await NotificationService.instance.cancelById(notifId);
      }
      await DatabaseHelper.instance.deleteWhere(
        'plants',
        where: 'id = ? AND user_id IN (?, ?)',
        whereArgs: [id, DatabaseHelper.demoUserId, _userId],
      );
    } catch (_) {}
  }

  void clearAllPlants() {
    _plants.clear();
    _personalByUser.remove(_userId);
    notifyListeners();
    _clearPlantsInDb();
  }

  Future<void> _clearPlantsInDb() async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.deleteWhere(
        'plants',
        where: 'user_id = ?',
        whereArgs: [_userId],
      );
    } catch (_) {}
  }

  void resetToDefault() {
    _plants = _composeVisiblePlants(_userId);
    _searchQuery = '';
    _selectedFilter = 'Semua';
    notifyListeners();
    _resetPlantsInDb();
  }

  Future<void> _resetPlantsInDb() async {
    if (kIsWeb) return;
    try {
      await _seedBuiltInPlantsIfNeeded();
    } catch (_) {}
  }

  List<PlantModel> get allPlants => List.unmodifiable(_plants);

  List<dynamic> getScansForPlant(String plantId) => const [];
}
