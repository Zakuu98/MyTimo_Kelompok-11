import '../../../models/plant_model.dart';
import '../../../models/scan_history_model.dart';
import '../../../providers/plant_provider.dart';
import '../../../providers/scan_history_provider.dart';
import '../../../providers/treatment_provider.dart';
import '../models/diagnosis_summary.dart';
import '../models/plant_summary.dart';
import '../models/statistics_models.dart';
import 'diagnosis_repository_interface.dart';
import 'plant_repository_interface.dart';
import 'scan_count_repository_interface.dart';
import 'treatment_repository_interface.dart';

/// Implementasi Read-Only [PlantRepositoryInterface] yang membaca langsung dari [PlantProvider] & [ScanHistoryProvider].
class SharedPlantRepository implements PlantRepositoryInterface {
  final PlantProvider plantProvider;
  final ScanHistoryProvider scanHistoryProvider;

  const SharedPlantRepository({
    required this.plantProvider,
    required this.scanHistoryProvider,
  });

  @override
  Future<int> getPlantCount() async => plantProvider.plants.length;

  @override
  Future<List<PlantSummary>> getPlantSummaries() async {
    return plantProvider.plants.map((plant) {
      final scans = scanHistoryProvider.getScansForPlant(
        plantId: plant.id,
        plantName: plant.name,
      );
      final sortedScans = List<ScanHistoryItem>.from(scans)
        ..sort((a, b) => b.date.compareTo(a.date));
      final latestPhoto = sortedScans.isNotEmpty &&
              sortedScans.first.imageAsset.isNotEmpty
          ? sortedScans.first.imageAsset
          : (plant.imagePath.isNotEmpty ? plant.imagePath : null);
      return PlantSummary(
        id: plant.id,
        name: plant.name,
        imagePath: plant.imagePath.isNotEmpty ? plant.imagePath : latestPhoto,
        photoPath: latestPhoto,
        isActive: true,
        scanCount: scans.length,
        plantedDate: DateTime.now().subtract(Duration(days: plant.hst)),
      );
    }).toList();
  }
}

/// Implementasi Read-Only [ScanCountRepositoryInterface] yang membaca dari [ScanHistoryProvider].
class SharedScanCountRepository implements ScanCountRepositoryInterface {
  final PlantProvider plantProvider;
  final ScanHistoryProvider scanHistoryProvider;

  const SharedScanCountRepository({
    required this.plantProvider,
    required this.scanHistoryProvider,
  });

  @override
  Future<int> getScanCount(String plantId) async {
    final plant = _findPlant(plantId);
    return scanHistoryProvider.countForPlant(
      plantId: plantId,
      plantName: plant?.name,
    );
  }

  PlantModel? _findPlant(String plantId) {
    try {
      return plantProvider.plants.firstWhere((p) => p.id == plantId);
    } catch (_) {
      return null;
    }
  }
}

/// Implementasi Read-Only [DiagnosisRepositoryInterface] yang membaca dari [ScanHistoryProvider].
class SharedDiagnosisRepository implements DiagnosisRepositoryInterface {
  final PlantProvider plantProvider;
  final ScanHistoryProvider scanHistoryProvider;

  const SharedDiagnosisRepository({
    required this.plantProvider,
    required this.scanHistoryProvider,
  });

  DiagnosisSummary _toSummary(ScanHistoryItem item) {
    final normalizedDisease = item.diseaseName.toLowerCase() == 'daun sehat'
        ? 'Sehat'
        : item.diseaseName;
    return DiagnosisSummary(
      scanId: item.id,
      diseaseName: normalizedDisease,
      confidence: (item.confidence / 100.0).clamp(0.0, 1.0),
      date: item.date,
      photoPath: item.imageAsset.isNotEmpty ? item.imageAsset : null,
      note: item.notes.isNotEmpty ? item.notes : null,
    );
  }

  PlantModel? _findPlant(String plantId) {
    try {
      return plantProvider.plants.firstWhere((p) => p.id == plantId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<DiagnosisSummary?> getLatestDiagnosis(String plantId) async {
    final list = await getDiagnosisHistory(plantId);
    return list.isEmpty ? null : list.first;
  }

  @override
  Future<List<DiagnosisSummary>> getRecentDiagnoses(
    String plantId, {
    int limit = 2,
  }) async {
    final list = await getDiagnosisHistory(plantId);
    return list.take(limit).toList();
  }

  @override
  Future<List<DiagnosisSummary>> getDiagnosisHistory(String plantId) async {
    final plant = _findPlant(plantId);
    final scans = scanHistoryProvider.getScansForPlant(
      plantId: plantId,
      plantName: plant?.name,
    );
    final sorted = List<ScanHistoryItem>.from(scans)
      ..sort((a, b) => b.date.compareTo(a.date));
    return sorted.map(_toSummary).toList();
  }

  @override
  Future<List<PlantDiagnosisEntry>> getAllDiagnoses() async {
    final entries = <PlantDiagnosisEntry>[];
    for (final item in scanHistoryProvider.items) {
      String resolvedPlantId = item.plantId;
      if (resolvedPlantId.isEmpty) {
        try {
          resolvedPlantId = plantProvider.plants
              .firstWhere(
                (p) => p.name.toLowerCase() == item.plantName.toLowerCase(),
              )
              .id;
        } catch (_) {
          resolvedPlantId = item.plantName;
        }
      }
      entries.add(
        PlantDiagnosisEntry(
          plantId: resolvedPlantId,
          plantName: item.plantName,
          diagnosis: _toSummary(item),
        ),
      );
    }
    entries.sort((a, b) => b.diagnosis.date.compareTo(a.diagnosis.date));
    return entries;
  }

  @override
  Future<DiagnosisSummary?> getDiagnosisByScanId(String scanId) async {
    try {
      final item =
          scanHistoryProvider.items.firstWhere((e) => e.id == scanId);
      return _toSummary(item);
    } catch (_) {
      return null;
    }
  }
}

/// Implementasi Read-Only [TreatmentRepositoryInterface] yang membaca dari [TreatmentProvider] & [PlantProvider].
class SharedTreatmentRepository implements TreatmentRepositoryInterface {
  final PlantProvider plantProvider;
  final TreatmentProvider treatmentProvider;

  const SharedTreatmentRepository({
    required this.plantProvider,
    required this.treatmentProvider,
  });

  @override
  Future<String?> getActiveTreatmentSummary(String plantId) async {
    String? plantName;
    try {
      plantName = plantProvider.plants.firstWhere((p) => p.id == plantId).name;
    } catch (_) {}

    for (final plan in treatmentProvider.activePlans) {
      if (plantName != null &&
          plan.plantName.toLowerCase() == plantName.toLowerCase()) {
        return '${plan.diseaseName} (${plan.progressPercent}%)';
      }
    }
    return null;
  }

  @override
  Future<String?> getTreatmentSummaryForScan(String scanId) async {
    return null;
  }
}
