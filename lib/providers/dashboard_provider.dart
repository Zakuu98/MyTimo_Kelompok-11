import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/disease_catalog.dart';
import '../models/disease_model.dart';
import '../models/diagnosis_history_model.dart';
import '../models/weather_stat_model.dart';

class DashboardProvider extends ChangeNotifier {
  WeatherStatModel _weatherStat = const WeatherStatModel(
    location: 'Lembang',
    temperature: '24°C',
    humidity: '76%',
    humidityAlertTitle: 'Kelembapan Tinggi 76% AI',
    humidityBadgeText: 'Waspada Jamur!',
    totalDetections: 12,
    healthyPercentage: 75,
    activeThreatCount: 3,
  );

  final List<DiseaseModel> _diseases = [
    const DiseaseModel(
      id: 'early_blight',
      localName: 'Early Blight',
      scientificName: 'Alternaria solani',
      category: 'Jamur',
      description:
          'Bercak cincin konsentris coklat kehitaman pada daun bagian bawah tanaman tomat. Menyebabkan daun mengering dan gugur sebelum panen.',
      treatmentSteps: [
        'Pangkas daun yang terinfeksi dan buang jauh dari area kebun.',
        'Semprotkan fungisida kontak berbahan aktif Mankozeb 2-3 g/L.',
        'Atur jarak tanam agar sirkulasi udara lebih lancar.',
      ],
      preventionSteps: [
        'Lakukan rotasi tanaman non-Solanaceae minimal 2 musim.',
        'Gunakan mulsa plastik perak untuk menekan percikan air tanah.',
        'Hindari penyiraman daun secara langsung (overhead watering).',
      ],
      imagePath: 'assets/images/hero_tomatoes.webp',
    ),
    const DiseaseModel(
      id: 'dis_01',
      localName: 'Late Blight',
      scientificName: 'Phytophthora infestans',
      category: 'Jamur',
      description:
          'Penyakit hawar daun dan busuk buah yang disebabkan oleh jamur air Phytophthora. Sangat cepat menyebar pada kelembapan tinggi dan suhu sejuk.',
      treatmentSteps: [
        'Pangkas segera bagian daun atau ranting yang terinfeksi dan jangan jadikan kompos.',
        'Aplikasikan fungisida kontak (mancozeb/tembaga hidroksida) sesuai dosis anjuran.',
        'Tingkatkan sirkulasi udara dengan mengurangi kepadatan kanopi.',
      ],
      preventionSteps: [
        'Gunakan bibit tahan dan perlakuan benih sebelum tanam.',
        'Hindari penyiraman sistem sprinkler/overhead di sore hari.',
        'Lakukan pemantauan rutin saat cuaca lembap atau sering berkabut.',
      ],
      imagePath: 'assets/images/disease_late_blight.webp',
    ),
    const DiseaseModel(
      id: 'dis_02',
      localName: 'Septoria',
      scientificName: 'Septoria lycopersici',
      category: 'Jamur',
      description:
          'Bercak daun berukuran kecil melingkar dengan bagian tengah kelabu dan tepi gelap. Umumnya menyerang daun bagian bawah tanaman tomat.',
      treatmentSteps: [
        'Petik dan musnahkan daun tua yang memiliki bercak septoria.',
        'Gunakan mulsa plastik perak untuk menahan spora dari tanah memercik ke daun.',
        'Semprot fungisida protektif pada daun bagian bawah secara merata.',
      ],
      preventionSteps: [
        'Rotasi tanaman dengan famili selain Solanaceae selama 2-3 tahun.',
        'Jaga jarak tanam ideal minimal 50-60 cm antar tanaman.',
        'Pastikan drainase bedengan mengalir lancar tanpa genangan air.',
      ],
      imagePath: 'assets/images/disease_septoria.webp',
    ),
  ];

  final List<DiagnosisHistoryModel> _recentDiagnoses = [
    const DiagnosisHistoryModel(
      id: 'diag_01',
      title: 'Busuk Buah (Phytophthora)',
      confidence: 96.5,
      timeLabel: 'Hari ini, 09:30',
      locationTag: 'Blok B2',
      isHealthy: false,
      statusText: 'Butuh Obat',
    ),
    const DiagnosisHistoryModel(
      id: 'diag_02',
      title: 'Tanaman Sehat',
      confidence: 99.2,
      timeLabel: 'Kemarin,',
      locationTag: 'Rumah Kaca 1',
      isHealthy: true,
      statusText: 'Sehat',
    ),
  ];

  String _searchQuery = '';
  String _userId = DatabaseHelper.demoUserId;

  DashboardProvider() {
    initFromDatabase();
  }

  String get userId => _userId;

  Future<void> syncUser(String userId) async {
    if (_userId == userId) return;
    _userId = userId;
    notifyListeners();
    await initFromDatabase();
  }

  Future<void> initFromDatabase() async {
    if (kIsWeb) return;
    try {
      final diseaseRows = await DatabaseHelper.instance.queryAll('diseases');
      final existingIds = diseaseRows.map((r) => r['id'] as String).toSet();
      final missingDiseases = DiseaseCatalog.allDiseases
          .where((d) => !existingIds.contains(d.id))
          .toList();
      for (final disease in missingDiseases) {
        await DatabaseHelper.instance.insert('diseases', {
          'id': disease.id,
          'local_name': disease.localName,
          'scientific_name': disease.scientificName,
          'category': disease.category,
          'description': disease.description,
          'treatment_steps': jsonEncode(disease.treatmentSteps),
          'prevention_steps': jsonEncode(disease.preventionSteps),
          'image_path': disease.imagePath,
        });
      }
      if (diseaseRows.isNotEmpty) {
        final loadedDiseases = diseaseRows.map(_diseaseFromRow).toList();
        _diseases
          ..clear()
          ..addAll(loadedDiseases)
          ..addAll(missingDiseases);
      } else {
        _diseases
          ..clear()
          ..addAll(DiseaseCatalog.allDiseases);
      }

      await _seedBuiltInDiagnosesIfNeeded();

      final diagnosisRows = await DatabaseHelper.instance.queryWhere(
        'diagnoses',
        where: 'user_id IN (?, ?)',
        whereArgs: [DatabaseHelper.demoUserId, _userId],
        orderBy: 'diagnosed_at DESC',
      );
      if (diagnosisRows.isNotEmpty) {
        final loaded = diagnosisRows.map(_diagnosisFromRow).toList();
        _recentDiagnoses
          ..clear()
          ..addAll(loaded);
      }

      final plantRows = await DatabaseHelper.instance.queryWhere(
        'plants',
        where: 'user_id IN (?, ?)',
        whereArgs: [DatabaseHelper.demoUserId, _userId],
      );
      final totalPlants = plantRows.length;
      final healthyPlants = plantRows
          .where((r) => ((r['status'] as String?) ?? '').toLowerCase() == 'sehat')
          .length;
      final carePlants = plantRows.where((r) {
        final s = ((r['status'] as String?) ?? '').toLowerCase();
        return s == 'perlu rawat' || s == 'parah';
      }).length;
      final healthyPct =
          totalPlants > 0 ? ((healthyPlants / totalPlants) * 100).round() : 0;
      _weatherStat = _weatherStat.copyWith(
        totalDetections: totalPlants,
        activeThreatCount: carePlants,
        healthyPercentage: healthyPct,
      );

      notifyListeners();
    } catch (_) {
    }
  }

  Future<void> _seedBuiltInDiagnosesIfNeeded() async {
    final alreadySeeded =
        await DatabaseHelper.instance.getMeta('seeded_diagnoses');
    if (alreadySeeded == '1') return;

    final existingDiag = await DatabaseHelper.instance.queryWhere(
      'diagnoses',
      where: 'user_id = ?',
      whereArgs: [DatabaseHelper.demoUserId],
    );
    final existingIds = existingDiag.map((r) => r['id'] as String).toSet();

    final scanRows = await DatabaseHelper.instance.queryWhere(
      'scan_history',
      where: 'user_id = ?',
      whereArgs: [DatabaseHelper.demoUserId],
    );
    if (scanRows.isEmpty) return;
    final scanIds = scanRows.map((r) => r['id'] as String).toSet();

    const builtInDiagnoses = [
      (
        id: 'diag_01',
        scanId: 'scan-1',
        plantId: 'plt_01',
        disease: 'Early Blight',
        confidence: 94.2,
        at: '2026-10-06T14:20:00.000',
      ),
      (
        id: 'diag_02',
        scanId: 'scan-2',
        plantId: 'plt_02',
        disease: 'Daun Sehat',
        confidence: 98.0,
        at: '2026-10-04T09:15:00.000',
      ),
      (
        id: 'diag_03',
        scanId: 'scan-3',
        plantId: 'plt_03',
        disease: 'Late Blight',
        confidence: 89.5,
        at: '2026-10-01T16:30:00.000',
      ),
      (
        id: 'diag_04',
        scanId: 'scan-4',
        plantId: 'plt_01',
        disease: 'Daun Sehat',
        confidence: 99.1,
        at: '2026-09-20T11:00:00.000',
      ),
      (
        id: 'diag_05',
        scanId: 'scan-5',
        plantId: 'plt_04',
        disease: 'Early Blight',
        confidence: 82.0,
        at: '2026-09-19T08:00:00.000',
      ),
      (
        id: 'diag_06',
        scanId: 'scan-6',
        plantId: 'plt_02',
        disease: 'Early Blight',
        confidence: 87.5,
        at: '2026-09-15T08:40:00.000',
      ),
      (
        id: 'diag_07',
        scanId: 'scan-7',
        plantId: 'plt_03',
        disease: 'Septoria Leaf Spot',
        confidence: 84.0,
        at: '2026-09-18T10:15:00.000',
      ),
      (
        id: 'diag_08',
        scanId: 'scan-8',
        plantId: 'plt_04',
        disease: 'Daun Sehat',
        confidence: 96.5,
        at: '2026-10-10T08:30:00.000',
      ),
    ];

    for (final d in builtInDiagnoses) {
      if (!existingIds.contains(d.id) && scanIds.contains(d.scanId)) {
        await DatabaseHelper.instance.insertIgnore('diagnoses', {
          'id': d.id,
          'user_id': DatabaseHelper.demoUserId,
          'scan_id': d.scanId,
          'plant_id': d.plantId,
          'disease_name': d.disease,
          'confidence': d.confidence,
          'validation_status': 'valid',
          'notes': '',
          'diagnosed_at': d.at,
        });
      }
    }
    await DatabaseHelper.instance.setMeta('seeded_diagnoses', '1');
  }

  DiseaseModel _diseaseFromRow(Map<String, dynamic> row) {
    List<String> decodeSteps(dynamic raw) {
      if (raw is String && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString()).toList();
          }
        } catch (_) {}
      }
      return const [];
    }

    return DiseaseModel(
      id: row['id'] as String,
      localName: row['local_name'] as String,
      scientificName: row['scientific_name'] as String,
      category: row['category'] as String,
      description: row['description'] as String,
      treatmentSteps: decodeSteps(row['treatment_steps']),
      preventionSteps: decodeSteps(row['prevention_steps']),
      imagePath: row['image_path'] as String,
    );
  }

  DiagnosisHistoryModel _diagnosisFromRow(Map<String, dynamic> row) {
    final diseaseName = row['disease_name'] as String;
    final confidence = (row['confidence'] as num).toDouble();
    final diagnosedAt =
        DateTime.tryParse((row['diagnosed_at'] as String?) ?? '');
    final isHealthy = diseaseName.toLowerCase().contains('sehat');
    return DiagnosisHistoryModel(
      id: row['id'] as String,
      title: diseaseName,
      confidence: confidence,
      timeLabel: diagnosedAt != null ? _formatDiagnosisTime(diagnosedAt) : 'Baru saja',
      locationTag: (row['plant_id'] as String?) ?? '',
      isHealthy: isHealthy,
      statusText: isHealthy ? 'Sehat' : 'Perlu Rawat',
      notes: (row['notes'] as String?) ?? '',
      scanId: row['scan_id'] as String?,
      plantId: row['plant_id'] as String?,
      validationStatus: (row['validation_status'] as String?) ?? 'valid',
    );
  }

  static String _formatDiagnosisTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}, $hour:$min';
  }

  WeatherStatModel get weatherStat => _weatherStat;
  List<DiseaseModel> get diseases => List.unmodifiable(_diseases);
  List<DiagnosisHistoryModel> get recentDiagnoses => List.unmodifiable(_recentDiagnoses);
  String get searchQuery => _searchQuery;

  DiseaseModel findDisease(String query) {
    return DiseaseCatalog.findByNameOrId(query, extraSources: _diseases);
  }

  void setSearchQuery(String query) {
    final trimmed = query.trim();
    if (_searchQuery != trimmed) {
      _searchQuery = trimmed;
      notifyListeners();
    }
  }

  void incrementPlantCount() {
    final total = _weatherStat.totalDetections + 1;
    final healthy = total > 0
        ? (((total - _weatherStat.activeThreatCount) / total) * 100).round()
        : 100;
    _weatherStat = _weatherStat.copyWith(
      totalDetections: total,
      healthyPercentage: healthy,
    );
    notifyListeners();
  }

  void updateWeatherStat(WeatherStatModel newStat) {
    _weatherStat = newStat;
    notifyListeners();
  }

  void addDiagnosis(
    DiagnosisHistoryModel diagnosis, {
    String? scanId,
    String? plantId,
    String? diseaseName,
  }) {
    _recentDiagnoses.insert(0, diagnosis);
    final total = _weatherStat.totalDetections + 1;
    final active = diagnosis.isHealthy
        ? _weatherStat.activeThreatCount
        : _weatherStat.activeThreatCount + 1;
    final healthy = (((total - active) / total) * 100).round();

    _weatherStat = _weatherStat.copyWith(
      totalDetections: total,
      activeThreatCount: active,
      healthyPercentage: healthy,
    );

    notifyListeners();
    _insertDiagnosisToDb(
      diagnosis,
      scanId: scanId,
      plantId: plantId,
      diseaseName: diseaseName,
    );
  }

  Future<void> _insertDiagnosisToDb(
    DiagnosisHistoryModel diagnosis, {
    String? scanId,
    String? plantId,
    String? diseaseName,
  }) async {
    if (kIsWeb) return;
    if (scanId == null || scanId.isEmpty || plantId == null || plantId.isEmpty) {
      return;
    }
    try {
      var scanRows = await DatabaseHelper.instance.queryWhere(
        'scan_history',
        where: 'id = ?',
        whereArgs: [scanId],
      );
      if (scanRows.isEmpty) {
        await Future.delayed(const Duration(milliseconds: 120));
        scanRows = await DatabaseHelper.instance.queryWhere(
          'scan_history',
          where: 'id = ?',
          whereArgs: [scanId],
        );
      }
      if (scanRows.isEmpty) return;

      await DatabaseHelper.instance.insert('diagnoses', {
        'id': diagnosis.id,
        'user_id': _userId,
        'scan_id': scanId,
        'plant_id': plantId,
        'disease_name': diseaseName ?? diagnosis.title,
        'confidence': diagnosis.confidence,
        'validation_status': diagnosis.confidence < 60 ? 'low_confidence' : 'valid',
        'notes': diagnosis.notes,
        'diagnosed_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  bool updateDiagnosisNote(String id, String newNotes) {
    final idx = _recentDiagnoses.indexWhere((d) => d.id == id);
    if (idx == -1) return false;
    _recentDiagnoses[idx] = _recentDiagnoses[idx].copyWith(notes: newNotes);
    notifyListeners();
    _updateDiagnosisNoteInDb(id, newNotes);
    return true;
  }

  Future<void> _updateDiagnosisNoteInDb(String id, String newNotes) async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.updateWhere(
        'diagnoses',
        {'notes': newNotes},
        where: 'id = ? AND user_id IN (?, ?)',
        whereArgs: [id, DatabaseHelper.demoUserId, _userId],
      );
    } catch (_) {}
  }

  bool deleteDiagnosis(String id) {
    final before = _recentDiagnoses.length;
    _recentDiagnoses.removeWhere((d) => d.id == id);
    if (_recentDiagnoses.length == before) return false;
    notifyListeners();
    _deleteDiagnosisFromDb(id);
    return true;
  }

  Future<void> _deleteDiagnosisFromDb(String id) async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.deleteWhere(
        'diagnoses',
        where: 'id = ? AND user_id IN (?, ?)',
        whereArgs: [id, DatabaseHelper.demoUserId, _userId],
      );
    } catch (_) {}
  }
}
