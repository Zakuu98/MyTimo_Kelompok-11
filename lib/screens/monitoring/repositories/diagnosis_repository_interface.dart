import '../models/diagnosis_summary.dart';
import '../models/statistics_models.dart';

abstract class DiagnosisRepositoryInterface {
  Future<DiagnosisSummary?> getLatestDiagnosis(String plantId);

  Future<List<DiagnosisSummary>> getRecentDiagnoses(String plantId, {int limit = 2});

  Future<List<DiagnosisSummary>> getDiagnosisHistory(String plantId);

  Future<List<PlantDiagnosisEntry>> getAllDiagnoses();

  Future<DiagnosisSummary?> getDiagnosisByScanId(String scanId);
}

class MockDiagnosisRepository implements DiagnosisRepositoryInterface {
  final Map<String, List<DiagnosisSummary>> sampleHistories;
  final Map<String, String> plantNames;
  final Duration delay;

  static const Map<String, String> _defaultPlantNames = {
    'plant_cherry_a': 'Tomat Cherry Blok A',
    'plant_servo_b': 'Tomat Servo Bedeng 1',
    'plant_mawar_c': 'Tomat Mawar Bedeng 4',
    'plant_roma_b': 'Tomat Roma Bedeng 2',
  };

  static const Set<String> _compatibilityAliasIds = {
    'plant_beef_b',
    'plant_roma_c',
  };

  MockDiagnosisRepository({
    Map<String, List<DiagnosisSummary>>? sampleHistories,
    Map<String, String>? plantNames,
    this.delay = const Duration(milliseconds: 100),
  })  : sampleHistories = sampleHistories ?? _buildDefaultSampleHistories(),
        plantNames = plantNames ?? _defaultPlantNames;

  static Map<String, List<DiagnosisSummary>> _buildDefaultSampleHistories() {
    final now = DateTime.now();

    final cherryAHistories = [
      DiagnosisSummary(
        scanId: 'scan_003',
        diseaseName: 'Sehat',
        confidence: 0.98,
        date: now.subtract(const Duration(days: 2)),
        photoPath: null,
        note: 'Fase pemulihan normal tanpa gejala bercak baru.',
      ),
      DiagnosisSummary(
        scanId: 'scan_001',
        diseaseName: 'Early Blight',
        confidence: 0.94,
        date: now.subtract(const Duration(days: 19)),
        photoPath: null,
        note: 'Bercak cincin menyebar di 3 tangkai daun bawah.',
      ),
    ];

    final servoBHistories = [
      DiagnosisSummary(
        scanId: 'scan_004',
        diseaseName: 'Bacterial Spot',
        confidence: 0.91,
        date: now.subtract(const Duration(days: 5)),
        photoPath: null,
        note: 'Bintik basah kehitaman di tepi daun.',
      ),
    ];

    final romaHistories = [
      DiagnosisSummary(
        scanId: 'scan_roma_003',
        diseaseName: 'Late Blight',
        confidence: 0.90,
        date: now.subtract(const Duration(days: 2)),
        photoPath: null,
        note: 'Bercak minyak meluas ke daun tengah.',
      ),
      DiagnosisSummary(
        scanId: 'scan_roma_002',
        diseaseName: 'Late Blight',
        confidence: 0.87,
        date: now.subtract(const Duration(days: 10)),
        photoPath: null,
        note: 'Lesi pertama terdeteksi di daun bawah.',
      ),
      DiagnosisSummary(
        scanId: 'scan_roma_001',
        diseaseName: 'Sehat',
        confidence: 0.97,
        date: now.subtract(const Duration(days: 40)),
        photoPath: null,
        note: null,
      ),
    ];

    return {
      'plant_cherry_a': cherryAHistories,

      'plant_servo_b': servoBHistories,
      'plant_beef_b': servoBHistories,

      'plant_mawar_c': const [],
      'plant_roma_c': const [],

      'plant_roma_b': romaHistories,
    };
  }

  @override
  Future<DiagnosisSummary?> getLatestDiagnosis(String plantId) async {
    final recent = await getRecentDiagnoses(plantId, limit: 1);
    if (recent.isNotEmpty) {
      return recent.first;
    }
    return null;
  }

  @override
  Future<List<DiagnosisSummary>> getRecentDiagnoses(String plantId, {int limit = 2}) async {
    final all = await getDiagnosisHistory(plantId);
    return all.take(limit).toList();
  }

  @override
  Future<List<DiagnosisSummary>> getDiagnosisHistory(String plantId) async {
    if (delay > Duration.zero) await Future.delayed(delay);

    if (sampleHistories.containsKey(plantId)) {
      return sampleHistories[plantId]!;
    }

    return const [];
  }

  @override
  Future<DiagnosisSummary?> getDiagnosisByScanId(String scanId) async {
    if (delay > Duration.zero) {
      await Future.delayed(
        delay == const Duration(milliseconds: 100)
            ? const Duration(milliseconds: 50)
            : delay,
      );
    }
    for (final list in sampleHistories.values) {
      for (final diag in list) {
        if (diag.scanId == scanId) return diag;
      }
    }
    return null;
  }

  @override
  Future<List<PlantDiagnosisEntry>> getAllDiagnoses() async {
    if (delay > Duration.zero) await Future.delayed(delay);

    final entries = <PlantDiagnosisEntry>[];
    for (final mapEntry in sampleHistories.entries) {
      final plantId = mapEntry.key;
      if (_compatibilityAliasIds.contains(plantId)) {
        continue;
      }

      final resolvedName = plantNames[plantId] ?? plantId;
      for (final diag in mapEntry.value) {
        entries.add(
          PlantDiagnosisEntry(
            plantId: plantId,
            plantName: resolvedName,
            diagnosis: diag,
          ),
        );
      }
    }

    entries.sort((a, b) => b.diagnosis.date.compareTo(a.diagnosis.date));
    return entries;
  }
}

