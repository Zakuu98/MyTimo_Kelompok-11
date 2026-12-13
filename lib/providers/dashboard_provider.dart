import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/disease_model.dart';
import '../models/diagnosis_history_model.dart';
import '../models/weather_stat_model.dart';

/// Provider data untuk Dashboard Utama MyTimo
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

  DashboardProvider() {
    initFromDatabase();
  }

  /// Muat data referensi penyakit (`diseases`) dan riwayat diagnosis (`diagnoses`) dari SQLite.
  Future<void> initFromDatabase() async {
    if (kIsWeb) return;
    try {
      final diseaseRows = await DatabaseHelper.instance.queryAll('diseases');
      if (diseaseRows.isEmpty) {
        for (final disease in _diseases) {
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
      } else {
        _diseases
          ..clear()
          ..addAll(diseaseRows.map(_diseaseFromRow));
      }

      final diagnosisRows = await DatabaseHelper.instance.queryAll(
        'diagnoses',
        orderBy: 'diagnosed_at DESC',
      );
      if (diagnosisRows.isNotEmpty) {
        final loaded = diagnosisRows.map(_diagnosisFromRow).toList();
        _recentDiagnoses
          ..clear()
          ..addAll(loaded);
      }

      notifyListeners();
    } catch (_) {
      // Fallback aman saat berjalan di lingkungan unit/widget test tanpa sqflite
    }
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
    // Update stats accordingly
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
      // Pastikan scan_history sudah tersimpan terlebih dahulu sebelum insert FK diagnoses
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
        'scan_id': scanId,
        'plant_id': plantId,
        'disease_name': diseaseName ?? diagnosis.title,
        'confidence': diagnosis.confidence,
        'validation_status': 'valid',
        'diagnosed_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }
}
